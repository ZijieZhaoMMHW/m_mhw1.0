// Marine heatwaves and cold spells. GPL-3.0, see LICENSE.txt.
// The gateway owns all MATLAB API calls. Workers only access plain data,
// private time series and disjoint output sites. Build with build_mhw_mex.
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include "mex.h"
#include <algorithm>
#include <array>
#include <atomic>
#include <cmath>
#include <exception>
#include <limits>
#include <stdexcept>
#include <thread>
#include <vector>

namespace {
constexpr size_t year = 366;
const double missing = std::numeric_limits<double>::quiet_NaN();
using Buffer = std::vector<double>;
using Curve = std::array<double, year>;
using Row = std::array<double, 10>;
using Catalog = std::vector<Row>;
using Windows = std::array<std::vector<size_t>, year>;

void require(bool ok, const char* what) {
    if (!ok) throw std::invalid_argument(what);
}
bool dense(const mxArray* a) {
    return !mxIsSparse(a) && !mxIsComplex(a);
}
bool doubles(const mxArray* a) {
    return dense(a) && mxIsDouble(a);
}
size_t elements(const mxArray* a) { return mxGetNumberOfElements(a); }
bool whole(double x) {
    return std::isfinite(x) && std::abs(x) <= 2147483647.0 && std::floor(x)==x;
}
size_t dayIndex(double x) {
    require(x>=1 && x<=year && whole(x),"Invalid calendar day.");
    return static_cast<size_t>(x)-1;
}

struct Plan {
    size_t nx, ny, sites, nt, offset, tails, workers, block, width, duration, gap;
    bool warm, cells, seriesOnly, python, cached;
    const double *climate=nullptr, *cacheC=nullptr, *cacheQ=nullptr, *dates=nullptr;
    size_t first=0, span=0, longest=0;
    std::array<double,2> prob{};
    std::vector<size_t> day;
    Windows windows;
    std::array<size_t,year> split;

    // The R2020a moving mean resets its running sums every max(64,2*w)
    // output days. At the start of a window group all terms go into the
    // forward sum. Later windows combine a reverse suffix and a prefix.
    // Plan the split once for the middle year of a tripled calendar.
    void planSmooth() {
        const size_t before=width/2, after=width-before;
        const size_t tile=std::max<size_t>(64,2*width);
        for (size_t i=year;i<2*year;++i) {
            const size_t base=std::max(i/tile*tile,std::min(before,i));
            const size_t shift=(i-base)%width;
            const size_t lo=i>before ? i-before : 0;
            split[i-year]=shift ? std::min(3*year,i+after-shift) : lo;
        }
    }

    // All indices in windows are relative to the available observations.
    // Only use centres inside the supplied baseline. Its edges may have
    // observations outside the baseline or missing shoulder samples.
    void makeWindows(const mxArray* cd, size_t w, long long start, size_t records) {
        const size_t length=elements(cd);
        require(length>2*w && length<=2147483647u,"Invalid baseline calendar.");
        const double* cal=mxGetDoubles(cd);
        const long long end=start+static_cast<long long>(length);
        require(end>0 && start<static_cast<long long>(records),"No baseline coverage.");
        first=static_cast<size_t>(std::max(0LL,start));
        const size_t left=static_cast<size_t>(std::max(0LL,-start));
        span=std::min(records,static_cast<size_t>(end))-first;
        for (size_t center=w; center<length-w; ++center) {
            const size_t d=dayIndex(cal[center]);
            if (d==59) continue; // interpolate February 29 after reduction
            auto& idx=windows[d];
            size_t lo=std::max(left,center-w);
            const size_t hi=std::min(left+span,center+w+1);
            if (!idx.empty()) lo=std::max(lo,left+idx.back()+1);
            for (size_t i=lo; i<hi; ++i) {
                if (2*w>=365 && (i<w || i>=length-w) && dayIndex(cal[i])==d) continue;
                idx.push_back(i-left);
            }
            longest=std::max(longest,idx.size());
        }
    }

    // Arguments are X, climate, climate calendar, detection DOY, YYYYMMDD,
    // probabilities, scalar options, optional cached C and Q.
    // Options in order: worker limit, block size, warm first, detection
    // offset, padded climate offset, window radius, smoothing width,
    // minimum duration, maximum gap, layout (table 0, cell 1, series 2), Type 7 flag.
    explicit Plan(const mxArray* in[]) {
        require(dense(in[0]) && (mxIsDouble(in[0]) || mxIsSingle(in[0])) &&
            elements(in[0]) && mxGetNumberOfDimensions(in[0])<=3,"Invalid SST.");
        for (size_t i=1;i<9;++i) require(doubles(in[i]),"Expected real double arguments.");
        require(elements(in[6])==11,"Invalid options.");
        const double* p=mxGetDoubles(in[6]);
        for (size_t i=0;i<11;++i)
            require(whole(p[i]) && (p[i]>=0 || i==4),"Invalid integer option.");
        require(p[0]>=1 && p[0]<=8 && p[1]>=1 && p[2]<=1 && p[6]>=1 &&
                p[7]>=1 && p[9]<=2 && p[10]<=1,"Invalid option range.");
        const mwSize* shape=mxGetDimensions(in[0]);
        nx=shape[0]; ny=shape[1]; sites=nx*ny;
        block=std::min(sites,static_cast<size_t>(p[1]));
        workers=std::min(block,static_cast<size_t>(p[0]));
        warm=p[2]!=0; offset=static_cast<size_t>(p[3]);
        width=static_cast<size_t>(p[6]); duration=static_cast<size_t>(p[7]);
        gap=static_cast<size_t>(p[8]); cells=p[9]==1; seriesOnly=p[9]==2; python=p[10]!=0;
        nt=elements(in[3]); tails=elements(in[5]);
        require(tails==1 || tails==2,"Expected one or two tails.");
        require(nt && elements(in[4])==(seriesOnly ? 0 : nt) && offset+nt<=elements(in[0])/sites,
                "Invalid detection calendar.");
        require(sites<=std::numeric_limits<size_t>::max()/std::max(nt,year)/tails/sizeof(double),
                "Grid is too large.");
        for (size_t k=0;k<tails;++k) {
            prob[k]=mxGetDoubles(in[5])[k];
            require(prob[k]>=0 && prob[k]<=1,"Invalid percentile.");
        }
        dates=mxGetDoubles(in[4]);
        day.reserve(nt);
        for(size_t i=0;i<nt;++i) day.push_back(dayIndex(mxGetDoubles(in[3])[i]));
        cached=elements(in[7])!=0;
        if (cached) {
            require(elements(in[7])==sites*year && elements(in[8])==sites*year*tails,
                    "Invalid cached curves.");
            cacheC=mxGetDoubles(in[7]); cacheQ=mxGetDoubles(in[8]);
        } else {
            require(elements(in[1]) && elements(in[1])%sites==0,"Invalid baseline grid.");
            climate=mxGetDoubles(in[1]);
            planSmooth();
            makeWindows(in[2],static_cast<size_t>(p[5]),static_cast<long long>(p[4]),
                        elements(in[1])/sites);
        }
    }
};

// Select two neighboring order statistics in linear expected time. Interpolate
// in the same operation order as quantile (Type 5) or interp1 (Type 7).
double percentile(Buffer& x, double p, bool python) {
    const size_t n=x.size();
    if (!n) return missing;
    if (n==1) return x[0];
    const volatile double scaled=(python ? n-1 : n)*p;
    const double rank=python ? 1.0+scaled : scaled;
    const double half=python ? 0.0 : 0.5;
    if (rank<=1.0-half) return *std::min_element(x.begin(),x.end());
    if (rank>=n-half) return *std::max_element(x.begin(),x.end());
    const size_t j=static_cast<size_t>(std::floor(rank+half));
    auto lo=x.begin()+(j-1);
    std::nth_element(x.begin(),lo,x.end());
    const double delta=rank-j;
    if (delta == -half || j>=n) return *lo;
    const double hi=*std::min_element(lo+1,x.end());
    if (*lo==hi) return *lo;
    if (python) {
        const volatile double a=(1.0-delta)*(*lo);
        const volatile double b=delta*hi;
        return a+b;
    }
    const volatile double a=(0.5-delta)*(*lo);
    const volatile double b=(0.5+delta)*hi;
    return a+b;
}

struct Sum {
    double total=0;
    size_t count=0;
    void add(double v) {
        if (!std::isnan(v)) { total+=v; ++count; }
    }
    double mean() const { return count ? total/count : missing; }
};

// A backward sweep stores the suffixes. A forward sweep completes each
// moving mean. No subtraction of old samples or cumulative roundoff drift.
void smooth(Curve& x,const Plan& p) {
    Sum leap; leap.add(x[58]); leap.add(x[60]); x[59]=leap.mean();
    if (p.width==1) return;
    const size_t before=p.width/2, after=p.width-before;
    std::array<Sum,year> suffix;
    Sum partial;
    size_t j=0;
    for (size_t i=year;i>0;) {
        --i;
        if (i==year-1 || p.split[i]!=p.split[i+1]) {
            partial=Sum(); j=p.split[i];
        }
        const size_t lo=i+year>before ? i+year-before : 0;
        while (j>lo) partial.add(x[(--j)%year]);
        suffix[i]=partial;
    }
    Curve y;
    for (size_t i=0;i<year;++i) {
        if (i==0 || p.split[i]!=p.split[i-1]) {
            partial=Sum(); j=p.split[i];
        }
        const size_t hi=std::min(3*year,i+year+after);
        while (j<hi) partial.add(x[(j++)%year]);
        suffix[i].total+=partial.total;
        suffix[i].count+=partial.count;
        y[i]=suffix[i].mean();
    }
    x=y;
}

struct Output {
    double *clim=nullptr, *threshold=nullptr, *daily=nullptr, *category=nullptr;
    std::vector<Catalog> events;
    Output(const Plan& p,int n,mxArray* out[]) : events(p.seriesOnly ? 0 : p.sites*p.tails) {
        const auto grid=[&](int slot,size_t days,size_t tails)->double* {
            if (slot>=n) return nullptr;
            const mwSize shape[]={p.nx,p.ny,days,tails};
            out[slot]=mxCreateNumericArray(4,shape,mxDOUBLE_CLASS,mxREAL);
            double* a=mxGetDoubles(out[slot]);
            if (slot==0 || slot>=3) std::fill_n(a,p.sites*days*tails,missing);
            return a;
        };
        if (p.seriesOnly) {
            if (n==1) {
                daily=grid(0,p.nt,p.tails);
                return;
            }
            // Keep the original [~,mclim,m90,mhw_ts,category_ts] positions.
            out[0]=mxCreateDoubleMatrix(0,0,mxREAL);
        }
        clim=grid(1,year,1); threshold=grid(2,year,p.tails);
        daily=grid(3,p.nt,p.tails); category=grid(4,p.nt,p.tails);
    }

    static void append(const Catalog& events,double* dest,size_t height,size_t& row) {
        for (const Row& e : events) {
            for (size_t c=0;c<e.size();++c) dest[c*height+row]=e[c];
            ++row;
        }
    }
    mxArray* finish(const Plan& p) const {
        mxArray* result=mxCreateCellMatrix(1,p.tails);
        for (size_t k=0;k<p.tails;++k) {
            const Catalog* tail=events.data()+k*p.sites;
            if (p.cells) {
                mxArray* cells=mxCreateCellMatrix(p.nx,p.ny);
                mxSetCell(result,k,cells);
                for (size_t s=0;s<p.sites;++s) {
                    if (tail[s].empty()) continue;
                    size_t h=tail[s].size(), row=0;
                    mxArray* rows=mxCreateDoubleMatrix(h,10,mxREAL);
                    append(tail[s],mxGetDoubles(rows),h,row);
                    mxSetCell(cells,s,rows);
                }
            } else {
                size_t h=0,row=0;
                for (size_t s=0;s<p.sites;++s) h+=tail[s].size();
                mxArray* rows=mxCreateDoubleMatrix(h,10,mxREAL);
                mxSetCell(result,k,rows);
                double* data=mxGetDoubles(rows);
                // Match the public table order without a separate sort.
                for (size_t x=0;x<p.nx;++x)
                    for (size_t y=0;y<p.ny;++y) append(tail[x+p.nx*y],data,h,row);
            }
        }
        return result;
    }
};

struct Baseline {
    Curve c,q[2];
    void compute(const Plan& p,const double* ts,Buffer& samples) {
        for (size_t d=0;d<year;++d) {
            if (d==59) continue;
            samples.clear();
            double total=0;
            for (size_t i : p.windows[d]) {
                const double v=ts[i];
                if (!std::isnan(v)) { total+=v; samples.push_back(v); }
            }
            c[d]=samples.empty() ? missing : total/samples.size();
            for (size_t k=0;k<p.tails;++k)
                q[k][d]=percentile(samples,p.prob[k],p.python);
        }
        smooth(c,p);
        for (size_t k=0;k<p.tails;++k) smooth(q[k],p);
    }
    void transfer(const Plan& p,Output& out,size_t site) {
        for (size_t d=0;d<year;++d) {
            const size_t i=site+d*p.sites;
            if (p.cached) c[d]=p.cacheC[i];
            if (out.clim) out.clim[i]=c[d];
            for (size_t k=0;k<p.tails;++k) {
                const size_t j=i+k*year*p.sites;
                if (p.cached) q[k][d]=p.cacheQ[j];
                if (out.threshold) out.threshold[j]=q[k][d];
            }
        }
    }
};

// Runs are filtered before joining. The end of a run is exclusive.
// Joined gap days contribute to all metrics, including NaN propagation.
template<class T>
void detect(const Plan& p,Output& out,const Baseline& b,const T* t,size_t site,size_t tail) {
    const bool high=p.warm && tail==0;
    const Curve& q=b.q[tail];
    const auto hit=[&](size_t i) {
        const double limit=q[p.day[i]];
        return high ? t[i]>=limit : t[i]<=limit;
    };
    const auto emit=[&](size_t first,size_t last) {
        const size_t origin=site+p.sites*tail*p.nt;
        if (p.seriesOnly && !out.category) {
            for (size_t i=first;i<last;++i)
                out.daily[origin+p.sites*i]=static_cast<T>(t[i]-b.c[p.day[i]]);
            return;
        }
        T sum=0;
        double extreme=missing,level=missing;
        for (size_t i=first;i<last;++i) {
            const size_t d=p.day[i];
            const T a=static_cast<T>(t[i]-b.c[d]);
            if (!p.seriesOnly) {
                sum+=a;
                if (!std::isnan(a) && (std::isnan(extreme) || (high ? a>extreme : a<extreme)))
                    extreme=a;
            }
            const double step=q[d]-b.c[d];
            const double cat=std::floor(static_cast<T>(a/step));
            if (!std::isnan(cat) && (std::isnan(level) || cat>level)) level=cat;
            if (out.daily) out.daily[origin+p.sites*i]=a;
        }
        if (level>4) level=4;
        if (p.seriesOnly) {
            for (size_t i=first;i<last;++i) out.category[origin+p.sites*i]=level;
            return;
        }
        const size_t len=last-first;
        const T mean=sum/static_cast<T>(len);
        T ss=0;
        for (size_t i=first;i<last;++i) {
            const T residual=static_cast<T>(t[i]-b.c[p.day[i]])-mean;
            const volatile T square=residual*residual;
            ss+=square;
            if (out.category) out.category[origin+p.sites*i]=level;
        }
        // The historical int_var column contains the sample standard deviation.
        const T sd=std::sqrt(ss/static_cast<T>(len>1 ? len-1 : 1));
        out.events[site+tail*p.sites].push_back(Row{{p.dates[first],p.dates[last-1],
            double(len),extreme,mean,sd,sum,double(site%p.nx+1),double(site/p.nx+1),level}});
    };
    size_t first=0,last=0,i=0;
    while (i<p.nt) {
        while (i<p.nt && !hit(i)) ++i;
        if (i>=p.nt-1) break; // legacy final-day-only onset
        const size_t a=i++;
        while (i<p.nt && hit(i)) ++i;
        if (i-a<p.duration) continue;
        if (last && a-last>p.gap) { emit(first,last); last=0; }
        if (!last) first=a;
        last=i;
    }
    if (last) emit(first,last);
}

// Read adjacent sites together for each day, then work on contiguous time
// series. Scratch space is bounded by the number of workers and tile width.
template<class T>
void gather(const T* src,size_t stride,size_t count,size_t days,T* dest) {
    for (size_t i=0;i<days;++i)
        for (size_t j=0;j<count;++j) dest[j*days+i]=src[i*stride+j];
}

template<class T>
void run(const Plan& p,Output& out,const T* observations) {
    const bool scan=!p.seriesOnly || out.daily;
    const size_t tile=std::min<size_t>(8,p.block/p.workers);
    std::atomic<size_t> next(0);
    std::vector<std::exception_ptr> errors(p.workers);
    const auto worker=[&](size_t id) {
        try {
            Buffer climate(p.span*tile),samples;
            std::vector<T> obs(scan ? p.nt*tile : 0);
            samples.reserve(p.longest);
            Baseline base;
            while (true) {
                const size_t s=next.fetch_add(tile,std::memory_order_relaxed);
                if (s>=p.sites) break;
                const size_t count=std::min(p.sites-s,tile);
                if (!p.cached)
                    gather(p.climate+p.first*p.sites+s,p.sites,count,p.span,climate.data());
                if (scan) gather(observations+p.offset*p.sites+s,p.sites,count,p.nt,obs.data());
                for (size_t j=0;j<count;++j) {
                    if (!p.cached) {
                        const double* series=climate.data()+j*p.span;
                        if (std::all_of(series,series+p.span,[](double v){return std::isnan(v);})) {
                            base.c.fill(missing);
                            for (auto& curve : base.q) curve.fill(missing);
                            base.transfer(p,out,s+j);
                            continue;
                        }
                        base.compute(p,series,samples);
                    }
                    base.transfer(p,out,s+j);
                    if (!scan) continue;
                    for (size_t k=0;k<p.tails;++k)
                        detect(p,out,base,obs.data()+j*p.nt,s+j,k);
                }
            }
        } catch (...) { errors[id]=std::current_exception(); }
    };
    std::vector<std::thread> pool;
    pool.reserve(p.workers-1);
    try {
        for (size_t i=1;i<p.workers;++i) pool.emplace_back(worker,i);
        worker(0); // eight total, including the caller
    } catch (...) {
        for (auto& t : pool) t.join();
        throw;
    }
    for (auto& t : pool) t.join();
    for (const auto& e : errors) if (e) std::rethrow_exception(e);
}
} // namespace

void mexFunction(int nlhs,mxArray* out[],int nrhs,const mxArray* in[]) {
    if (nlhs<1 || nlhs>5 || nrhs!=9)
        mexErrMsgIdAndTxt("m_mhw:MexArguments","Use detect_cpu, detectc_cpu or detects_cpu.");
    try {
        const Plan p(in);
        Output result(p,nlhs,out);
        if (mxIsDouble(in[0])) run(p,result,mxGetDoubles(in[0]));
        else run(p,result,mxGetSingles(in[0]));
        if (!p.seriesOnly) out[0]=result.finish(p);
    } catch (const std::exception& e) {
        mexErrMsgIdAndTxt("m_mhw:MexCompute","%s",e.what());
    } catch (...) {
        mexErrMsgIdAndTxt("m_mhw:MexCompute","Unexpected C++ error.");
    }
}
