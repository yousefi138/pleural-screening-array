## ----globals -------------------------------------------------------------
packages <- c("eval.save", "knitr", "ggplot2", "dplyr") 
lapply(packages, require, character.only=T)

# set dirs  
dir <- paths
eval.save.dir(dir$cache)

file <- list()
file$samplesheet <- file.path(dir$release, "pleural-screening-samplesheet.csv")
file$joehanes <- file.path(dir$data, "joehanes2016-st2-bonf.csv")

## ----load.data -------------------------------------------------------------
pheno <- eval.ret("pheno") 
ret <- eval.ret("ret")
qc.summary <- eval.ret("qc.summary")
quant <- eval.ret("quant")
samplesheet <- as.data.frame(data.table::fread(file$samplesheet))
colnames(samplesheet) <- colnames(samplesheet) |>
                make.names()|>
                tolower()
samplesheet <- samplesheet |> 
				mutate(slide = as.character(slide))

smoke <- as.data.frame(data.table::fread(file$joehanes))

## ----desc -------------------------------------------------------------
samplesheet |> 
	count(source_file, slide) |>
	kable()

## ----dna.ng -------------------------------------------------------------
ggplot(quant, aes(x = dna_ng)) +
	geom_histogram() +
	labs(x = "DNA (ng)", y = "Count") +
	theme_bw()

## ----cpgs -------------------------------------------------------------
qc.summary$cpg.detectionp.summary$tab$passed <- !qc.summary$cpg.detectionp.summary$tab$outliers
qc.summary$cpg.detectionp.summary$tab |>
	count(passed)|>
	mutate(perc = 100*(n/nrow(qc.summary$cpg.detectionp.summary$tab))) |>
	kable()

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

## ----full.meffil -------------------------------------------------------------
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

plot.sex(qc.summary$sex.summary$tab)

## ----sex.quantity -------------------------------------------------------------
#	xy.diff is the difference between median log x and y signal (methylated + unmethylated)
#	x.signal <- median(log(mu$M[sites.x] + mu$U[sites.x], 2), na.rm=T)
#	y.signal <- median(log(mu$M[sites.y] + mu$U[sites.y], 2), na.rm=T)
#	xy.diff <- y.signal-x.signal

sex.tab <- 
	inner_join(qc.summary$sex.summary$tab, quant, 
		by = c("sample.name" = "sample_name"))

# counts per class
n_lab <- sex.tab |>
  count(expected_ng) |>
  mutate(lab = paste0(expected_ng, " (n = ", n, ")"))

lab_vec <- setNames(n_lab$lab, n_lab$expected_ng)

ggplot(sex.tab, aes(x = xy.diff,
                    fill   = factor(expected_ng),
                    colour = factor(expected_ng))) +
  geom_density(alpha = 0.4) +
  scale_fill_discrete(labels = lab_vec) +
  scale_colour_discrete(labels = lab_vec) +
  labs(fill = "expected_ng", colour = "expected_ng") +
  theme_bw()

## ----sex.declared -------------------------------------------------------------

# counts per class
n_lab <- sex.tab |>
  count(declared.sex) |>
  mutate(lab = paste0(declared.sex, " (n = ", n, ")"))

lab_vec <- setNames(n_lab$lab, n_lab$declared.sex)

ggplot(sex.tab, aes(x = xy.diff,
                    fill   = factor(declared.sex),
                    colour = factor(declared.sex))) +
  geom_density(alpha = 0.4) +
  scale_fill_discrete(labels = lab_vec) +
  scale_colour_discrete(labels = lab_vec) +
  labs(fill = "declared.sex", colour = "declared.sex") +
  theme_bw()

## ----meffil.sex -------------------------------------------------------------

sex.plots <- lapply(c(0,1), function(i){
			plot.sex(subset(sex.tab, expected_ng ==i))
})
names(sex.plots) <- paste("expected_ng", c(0,1), sep = "_")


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
			df <- model$ret$table |>
				tibble::rownames_to_column(var="probe.id")
			df$model_name <- name
			df
		}, names(ret), ret, SIMPLIFY=FALSE)
	) |>
	mutate(smoke = probe.id %in% smoke$probe.id) # add joehanes annot
}, "res.volc", redo=F)
res.volc <- eval.ret("res.volc")

## ----smoke -------------------------------------------------------------
res.volc |>
  filter(model_name %in% c("smoke_current", "cg05575921")) |>
  mutate(model_name = factor(model_name,
                             levels = c("smoke_current", "cg05575921"))) |>
  arrange(smoke) |>
  ggplot(aes(x = estimate, y = -log10(p.value), color = smoke)) +
  geom_point() +
  facet_wrap(~model_name, ncol = 2)+ 
  labs(color = "Joehanes et al (2016) smoking sites")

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

## ---- -------------------------------------------------------------
#res.volc |> 
#	filter(model_name == "smoke_current") |> 
#	count(smoke)
