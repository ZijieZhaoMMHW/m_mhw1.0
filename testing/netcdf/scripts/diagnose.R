# Usage: Rscript --vanilla diagnose.R tasman.nc OUTPUT_DIR previous_heatwaveR_events.csv
library(ncdf4)
library(data.table)
library(heatwaveR)
setDTthreads(1)
args <- commandArgs(trailingOnly=TRUE)
dest <- args[2]
dir.create(dest,showWarnings=FALSE,recursive=TRUE)
now <- function() proc.time()[["elapsed"]]
read_data <- function() {
  nc <- nc_open(args[1])
  on.exit(nc_close(nc))
  x <- ncvar_get(nc, "sst")
  day <- as.Date(ncvar_get(nc,"time"),origin="1982-01-01")
  xy <- which(!is.na(x[,,1]),arr.ind=TRUE)
  stopifnot(nrow(xy)==941,length(day)==12784)
  list(sst=x,dates=day,xy=xy)
}
climate <- function(d) {
  ts2clm(d,climatologyPeriod=c("1982-01-01","2005-12-31"),pctile=90,
         windowHalfWidth=5,smoothPercentile=TRUE,smoothPercentileWidth=31,roundClm=FALSE)
}
events <- function(d,cat) {
  detect_event(d,categories=cat,minDuration=5,joinAcrossGaps=TRUE,maxGap=2,roundRes=FALSE)
}
one <- function(i,z) {
  t0 <- now()
  xy <- z$xy[i,]
  d <- data.frame(t=z$dates,temp=z$sst[xy[1],xy[2],])
  t1 <- now()
  a <- climate(d)
  t2 <- now()
  b <- a[a$t>=as.Date("1993-01-01"),]
  t3 <- now()
  e <- events(b,TRUE)
  t4 <- now()
  list(e=e,times=c(prepare=t1-t0,ts2clm=t2-t1,slice=t3-t2,detect_with_class=t4-t3))
}
warm <- function() { z <- read_data();for(i in c(1,121,701)) one(i,z) }
warm()
invisible(gc())
start <- now()
z <- read_data()
read_s <- now()-start
ev <- lapply(1:941,function(i) {
  a <- one(i,z)
  if(i %% 200==0) cat('R',i,now()-start,'s\n')
  a
})
wall <- now()-start
times <- do.call(rbind,lapply(ev,function(e)e$times))
tab <- data.frame(wall_s=wall,read_s=read_s,as.list(colSums(times)),sites=941,events=sum(sapply(ev,function(e)nrow(e$e))))
print(tab)
fwrite(tab,file.path(dest,"R_full_times.csv"))
catalog <- rbindlist(lapply(1:941,function(i) {
  e <- ev[[i]]$e
  data.frame(x=unname(z$xy[i,1]),y=unname(z$xy[i,2]),start=format(e$date_start,"%Y%m%d"),
             end=format(e$date_end,"%Y%m%d"),duration=e$duration,
             peak=e$intensity_max,category=e$category)
}))
tmp <- tempfile()
fwrite(catalog,tmp)
stopifnot(unname(tools::md5sum(tmp))==unname(tools::md5sum(args[3])))
cat("Identical exported catalogue to previous run.\n")
# A/B on identical sites with alternating order and one precomputed ts2clm per site
idx <- round(seq(1,941,length.out=48))
ab <- lapply(seq_along(idx),function(j){
 i <- idx[j]
 xy <- z$xy[i,]
 d <- data.frame(t=z$dates,temp=z$sst[xy[1],xy[2],])
 a <- climate(d)
 b <- a[a$t>=as.Date('1993-01-01'),]
 for(on in if(j%%2==1)c(TRUE,FALSE) else c(FALSE,TRUE)){
    data <- copy(b)
    t0 <- now()
    e <- events(data,on)
    elapsed <- now()-t0
    if(on){yes <- elapsed; y <- e} else {no <- elapsed;n <- e$event}
 }
 for(k in c('date_start','date_end','duration','intensity_max')) stopifnot(all(as.numeric(y[[k]])==as.numeric(n[[k]])))
 data.frame(i=i,events=nrow(y),with_category=yes,without_category=no)
})
ab <- rbindlist(ab)
fwrite(ab,file.path(dest,"R_category_AB.csv"))
print(colSums(ab))
