## ----globals -------------------------------------------------------------
packages <- c("eval.save", "knitr", "ggplot2", "dplyr") 
lapply(packages, require, character.only=T)

# set dirs  
dir <- paths
eval.save.dir(dir$cache)

## ----load.data -------------------------------------------------------------
#pheno <- eval.ret("pheno") 
ret <- eval.ret("ret")
qc.summary <- eval.ret("qc.summary")
quant <- eval.ret("quant")

## ----sex.quantity -------------------------------------------------------------
sex.tab <- 
	inner_join(qc.summary$sex.summary$tab, quant, 
		by = c("sample.name" = "sample_name"))

ggplot(sex.tab, aes(x = xy.diff, fill = factor(expected_ng), colour = factor(expected_ng))) +
  geom_density(alpha = 0.4) +
  labs(fill = "expected_ng", colour = "expected_ng") +
  theme_bw()

## ----sex.declared -------------------------------------------------------------
ggplot(sex.tab, aes(x = xy.diff, fill = factor(declared.sex), colour = factor(declared.sex))) +
  geom_density(alpha = 0.4) +
  labs(fill = "declared.sex", colour = "declared.sex") +
  theme_bw()

## ----meffil.sex -------------------------------------------------------------
plot.sex <- function(dat)
{
    p1 <- (ggplot(dat, aes(y=1, x=xy.diff)) +
           geom_jitter(aes(shape=predicted.sex, colour=sex.mismatch), size=3) +
           scale_colour_manual(values=c("black", "red", "blue")) + ## alphabetic order: FALSE=black, TRUE=red, Unspecified sex=blue
           labs(shape="Predicted sex", x="XY diff", y="", colour="Incorrect\nprediction") +
           theme_bw() +
           theme(axis.ticks.y=element_blank(), axis.text.y=element_blank(), axis.line.y=element_blank()) +
           geom_vline(xintercept=unique(c(dat$upper, dat$lower)), linetype="dashed", colour="purple"))

    dat$status <- "good"
    dat$status[which(dat$outliers)] <- "outlier"
    dat$status[which(as.character(dat$sex.mismatch) == "TRUE")] <- "mismatched"
    return(p1)
}

sex.plots <- lapply(c(0,1), function(i){
			plot.sex(subset(sex.tab, expected_ng ==i))
})
names(sex.plots) <- paste("expected_ng", c(0,1), sep = "_")

## ----sex -------------------------------------------------------------
sites.x <- meffil::meffil.get.x.sites("msa")
sites.y <- meffil::meffil.get.y.sites("msa")
make_row <- function(sites, label) {
  in_bad <- sites %in% qc.summary$bad.cpg$name
  data.frame(
    set      = label,
    n_sites  = length(sites),
    n_good   = sum(!in_bad),
    pct_good = round(100 * mean(!in_bad), 2)
  )
}

res <- rbind(
  make_row(sites.x, "sites.x"),
  make_row(sites.y, "sites.y")
)
kable(res)

## ----hits -------------------------------------------------------------
hits <- sapply(ret, function(model){model$sum.ret$significant.sites})
hit.count <- data.frame(model = names(hits),
				n.hits = sapply(hits,length))
rownames(hit.count) <- NULL

vars <- c("malignant", "female","age", "smoke_current", "smoke_current_never",
		"hannum", "horvath", "cg05575921")
hit.count |> 
	subset(model %in% vars)|>
	kable()

## ----volcano -------------------------------------------------------------
eval.save({
	res.volc <- do.call(rbind, 
		mapply(function(name, model) {
			df <- model$ret$table
			df$model_name <- name
			df
		}, names(ret), ret, SIMPLIFY=FALSE)
	)
}, "res.volc", redo=F)
res.volc <- eval.ret("res.volc")

## ----smoke -------------------------------------------------------------
res.volc |>
	filter(model_name == "smoke_current"|model_name == "cg05575921") |>
	ggplot(aes(x = estimate, y = -log10(p.value))) +
	geom_point() +
	facet_wrap(~model_name, ncol = 2)

## ----age1 -------------------------------------------------------------
res.volc |>
	filter(model_name == "age"|model_name == "hannum") |>
	ggplot(aes(x = estimate, y = -log10(p.value))) +
	geom_point() +
	facet_wrap(~model_name, ncol = 2)

## ----age2 -------------------------------------------------------------
res.volc |>
	filter(model_name == "age"|model_name == "horvath") |>
	ggplot(aes(x = estimate, y = -log10(p.value))) +
	geom_point() +
	facet_wrap(~model_name, ncol = 2)

