# Rscript --vanilla run_heatwaveR.R tasman.nc RUN_DIR 3
library(ncdf4)
library(data.table)
library(heatwaveR)
setDTthreads(1)
args <- commandArgs(trailingOnly=TRUE)
src <- args[1]
dest <- args[2]
dir.create(dest,showWarnings=FALSE,recursive=TRUE)
runs <- as.integer(args[3])
read_input <- function() {
  f <- nc_open(src)
  on.exit(nc_close(f))
  a <- ncvar_get(f,"sst")
  dates <- as.Date(ncvar_get(f,"time"),origin="1982-01-01")
  # This particular NetCDF contains no partially masked cells.
  idx <- which(!is.na(a[,,1]),arr.ind=TRUE)
  stopifnot(identical(dim(a),c(32L,32L,12784L)),nrow(idx)==941)
  list(a=a,dates=dates,idx=idx)
}
one <- function(z,i) {
  pos <- z$idx[i,]
  d <- data.frame(t=z$dates,temp=z$a[pos[1],pos[2],])
  c1 <- ts2clm(d,climatologyPeriod=c("1982-01-01","2005-12-31"),
               pctile=90,windowHalfWidth=5,smoothPercentile=TRUE,
               smoothPercentileWidth=31,roundClm=FALSE)
  detect_event(c1[c1$t>=as.Date("1993-01-01"),],categories=TRUE,
               minDuration=5,joinAcrossGaps=TRUE,maxGap=2,roundRes=FALSE)
}
warm <- function() {
  z <- read_input()
  for(i in c(1,121,701)) {
    e <- one(z,i)
    stopifnot(all(c("date_start","date_end","duration","category","intensity_max") %in% names(e)))
  }
}
warm()
cat("heatwaveR",as.character(packageVersion("heatwaveR")),R.version$arch,"\n")
logs <- list()
for(r in seq_len(runs)) {
  gc()
  start <- proc.time()[["elapsed"]]
  z <- read_input()
  ev <- lapply(seq_len(nrow(z$idx)),function(i) {
    e <- one(z,i)
    if(i %% 200 == 0) cat("heatwaveR",r,i,proc.time()[["elapsed"]]-start,"\n")
    e
  })
  sec <- proc.time()[["elapsed"]]-start
  count <- sum(vapply(ev,nrow,integer(1)))
  cat("heatwaveR",r,count,sec,"\n")
  logs[[r]] <- data.frame(method="heatwaveR",run=r,seconds=sec,events=count)
  fwrite(rbindlist(logs),file.path(dest,"heatwaveR_times.csv"))
  catalog <- rbindlist(lapply(seq_along(ev), function(i) {
    e <- ev[[i]]
    if(!nrow(e)) return(NULL)
    data.frame(x=unname(z$idx[i,1]),y=unname(z$idx[i,2]),start=format(e$date_start,"%Y%m%d"),
               end=format(e$date_end,"%Y%m%d"),duration=e$duration,
               peak=e$intensity_max,category=e$category)
  }))
  if(r==1) {
    ref <- catalog
    fwrite(catalog,file.path(dest,"heatwaveR_events.csv"))
  } else stopifnot(identical(ref,catalog))
  rm(ev,z,catalog)
}
