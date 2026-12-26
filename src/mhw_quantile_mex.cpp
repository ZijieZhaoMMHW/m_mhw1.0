// Optional Type-5 quantiles for m_mhw. GPL-3.0, December 2026.
// Build from MATLAB with build_mhw_mex (C++11 or newer).
// Data are [time,site]. The parent thread handles all MATLAB API calls.
#include "mex.h"
#include <algorithm>
#include <cmath>
#include <limits>
#include <thread>
#include <vector>
#include <exception>
#include <stdexcept>

namespace {
using Indices = std::vector<size_t>;
using Buffer = std::vector<double>;

bool realDouble(const mxArray* x) {
    return x && mxIsDouble(x) && !mxIsSparse(x) && !mxIsComplex(x);
}

// Type 5 has knots at (j-1/2)/n. Select the lower order statistic and
// recover its upper neighbor from the remaining partition, without sorting.
double selectQuantile(Buffer& x, double p) {
    const size_t n = x.size();
    if (!n) return std::numeric_limits<double>::quiet_NaN();
    const double rank = p * static_cast<double>(n);
    if (rank <= 0.5) return *std::min_element(x.begin(), x.end());
    if (rank >= n - 0.5) return *std::max_element(x.begin(), x.end());
    const size_t j = static_cast<size_t>(std::floor(rank + 0.5));
    auto lo = x.begin() + (j - 1);
    std::nth_element(x.begin(), lo, x.end());
    const double delta = rank - static_cast<double>(j);
    if (delta == -0.5 || j >= n) return *lo;
    const double upper = *std::min_element(lo + 1, x.end());
    if (*lo == upper) return *lo;
    // Separate rounding preserves the MATLAB R2020a weighted sum.
    const volatile double a = (0.5 - delta) * (*lo);
    const volatile double b = (0.5 + delta) * upper;
    return a + b;
}

void compute(const mxArray* in[], mxArray*& out) {
    const size_t nt = mxGetM(in[0]), sites = mxGetN(in[0]);
    const size_t days = mxGetNumberOfElements(in[1]);
    const size_t tails = mxGetNumberOfElements(in[2]);
    const double* raw = mxGetDoubles(in[0]);
    const double* prob = mxGetDoubles(in[2]);
    const size_t workers = std::min(sites, static_cast<size_t>(mxGetScalar(in[3])));
    const mwSize dims[] = {sites, days, tails};
    out = mxCreateNumericArray(3, dims, mxDOUBLE_CLASS, mxREAL);
    double* result = mxGetDoubles(out);
    std::vector<Indices> windows(days);
    size_t longest = 0;
    for (size_t day = 0; day < days; ++day) {
        const mxArray* a = mxGetCell(in[1], day);
        if (!a || mxIsEmpty(a)) continue;
        if (!realDouble(a)) throw std::invalid_argument("Window indices must be real doubles.");
        const double* index = mxGetDoubles(a);
        size_t len = mxGetNumberOfElements(a);
        windows[day].reserve(len);
        for (size_t k = 0; k < len; ++k) {
            double t = index[k];
            if (!(t >= 1 && t <= nt && std::floor(t) == t))
                throw std::invalid_argument("Invalid time index.");
            windows[day].push_back(static_cast<size_t>(t)-1);
        }
        longest = std::max(longest,len);
    }
    std::vector<Buffer> work(workers);
    for (auto& buf : work) buf.reserve(longest);
    std::vector<std::exception_ptr> errors(workers);
    const auto calculate = [&](size_t id) {
        try {
            Buffer& buf = work[id];
            for (size_t s = id; s < sites; s += workers) {
                const double* ts = raw + s*nt;
                for (size_t d = 0; d < days; ++d) {
                    buf.clear();
                    for (size_t t : windows[d]) {
                        const double value = ts[t];
                        if (!std::isnan(value)) buf.push_back(value);
                    }
                    for (size_t j = 0; j < tails; ++j)
                        result[s + sites*(d+days*j)] = selectQuantile(buf,prob[j]);
                }
            }
        } catch (...) { errors[id] = std::current_exception(); }
    };
    std::vector<std::thread> pool;
    pool.reserve(workers);
    try {
        for (size_t id = 1; id < workers; ++id) pool.emplace_back(calculate,id);
        calculate(0);
    } catch (...) {
        for (auto& thread : pool) thread.join();
        throw;
    }
    for (auto& thread : pool) thread.join();
    for (const auto& err : errors) if (err) std::rethrow_exception(err);
}
} // namespace

void mexFunction(int nlhs, mxArray* plhs[], int nrhs, const mxArray* prhs[]) {
    if (nlhs != 1 || nrhs != 4 || !realDouble(prhs[0]) || mxIsEmpty(prhs[0]) ||
        mxGetNumberOfDimensions(prhs[0]) != 2 || !mxIsCell(prhs[1]) ||
        mxGetNumberOfElements(prhs[1]) != 366 || !realDouble(prhs[2]) ||
        mxIsEmpty(prhs[2]) || mxGetNumberOfElements(prhs[2]) > 2 ||
        !realDouble(prhs[3]) || mxGetNumberOfElements(prhs[3]) != 1)
        mexErrMsgIdAndTxt("mhw:arguments","Expected Q = mhw_quantile_mex(dataT, windows, p, workers).");
    const double n = mxGetScalar(prhs[3]);
    if (!(n >= 1 && n <= 256 && n == std::floor(n)))
        mexErrMsgIdAndTxt("mhw:workers","Workers must be an integer from 1 to 256.");
    for (size_t j=0; j<mxGetNumberOfElements(prhs[2]); ++j) {
        const double p = mxGetDoubles(prhs[2])[j];
        if (!(p >= 0 && p <= 1)) mexErrMsgIdAndTxt("mhw:probability","Use probabilities in [0,1].");
    }
    try {
        compute(prhs, plhs[0]);
    } catch (const std::exception& e) {
        mexErrMsgIdAndTxt("mhw:compute","%s",e.what());
    } catch (...) {
        mexErrMsgIdAndTxt("mhw:compute","Unexpected error in quantile calculation.");
    }
}
