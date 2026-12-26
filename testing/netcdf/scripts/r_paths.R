# Rscript --vanilla r_paths.R tasman.nc OUTPUT_DIR
library(ncdf4)
library(data.table)
library(heatwaveR)
setDTthreads(1)
args <- commandArgs(trailingOnly=TRUE)
f <- nc_open(args[1])
x <- ncvar_get(f,"sst")
dates <- as.Date(ncvar_get(f,"time"),origin="1982-01-01")
nc_close(f)
xy <- which(!is.na(x[,,1]),arr.ind=TRUE)
idx <- round(seq(1,941,length.out=48))
now <- function() proc.time()[["elapsed"]]
cost <- new.env(parent=emptyenv())
# Time selected nested calls in private copies of the top-level functions.
# The package namespace and original source files are untouched.
clocked <- function(fn,names) {
  env <- new.env(parent=environment(fn))
  for (nm in names) {
    local({
      key <- nm
      orig <- get(key,envir=environment(fn))
      env[[key]] <- function(...) {
        start <- now()
        answer <- orig(...)
        cost[[key]] <- cost[[key]]+now()-start
        answer
      }
    })
  }
  environment(fn) <- env
  fn
}
cl <- c("make_whole_fast","clim_spread","clim_calc_cpp","smooth_percentile")
de <- c("proto_event","category")
c1 <- clocked(heatwaveR::ts2clm,cl)
d1 <- clocked(heatwaveR::detect_event,de)
run <- function(i,version) {
  data <- data.frame(t=dates,temp=x[xy[i,1],xy[i,2],])
  for (key in c(cl,de)) cost[[key]] <- 0
  start <- now()
  if (version==1) {
    z <- c1(data,climatologyPeriod=c("1982-01-01","2005-12-31"),roundClm=FALSE)
    zz <- z[z$t>=as.Date('1993-01-01'),]
    mid <- now()
    e <- d1(zz,categories=TRUE,roundRes=FALSE)
  } else {
    z <- heatwaveR::ts2clm3(data,climatologyPeriod=c("1982-01-01","2005-12-31"),roundClm=FALSE)
    zz <- z[z$t>=as.Date('1993-01-01'),]
    mid <- now()
    out <- heatwaveR::detect_event3(zz,roundRes=FALSE)
    e <- as.data.frame(out$event)
    tt <- as.data.frame(out$climatology)
    names(tt)[1:4] <- c('t','temp','seas','thresh')
    cats <- heatwaveR::category(list(climatology=tt,event=e))
    e$category <- cats$category[match(e$event_no,cats$event_no)]
  }
  end <- now()
  row <- data.frame(site=i,path=version,climate_and_slice=mid-start,detection_and_class=end-mid,total=end-start)
  for (key in c(cl,de)) row[[key]] <- if(version==1)cost[[key]] else NA_real_
  list(e=e,row=row)
}
invisible(run(1,1));invisible(run(1,3))
rows <- list()
for (j in seq_along(idx)) {
  i <- idx[j]
  if(j%%2==1){a <- run(i,1); b <- run(i,3)} else {b <- run(i,3);a <- run(i,1)}
  aa <- a$e; bb <- b$e
  key <- function(e) paste(e$date_start,e$date_end)
  pos <- match(key(aa),key(bb))
  rows[[j]] <- data.frame(rbind(a$row,b$row),events=c(nrow(aa),nrow(bb)),matched=sum(!is.na(pos)),
    matched_category=sum(aa$category==bb$category[pos],na.rm=TRUE),
    peak_max_delta=max(abs(aa$intensity_max-bb$intensity_max[pos]),na.rm=TRUE))
}
res <- rbindlist(rows)
print(res[,lapply(.SD,sum,na.rm=TRUE),by=path])
fwrite(res,file.path(args[2],"R_paths.csv"))
