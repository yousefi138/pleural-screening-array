## ----globals -------------------------------------------------------------
packages <- c("eval.save", "dplyr", "ggplot2","tableone", "kableExtra")
lapply(packages, require, character.only=T)

dir <- paths

if(!dir.exists(dir$cache)) dir.create(dir$cache)
eval.save.dir(dir$cache)

## ----load.pheno -------------------------------------------------------------
pheno <- eval.ret("pheno")

## ----pheno.univariate -------------------------------------------------------------
cat <- vars <- c("female", "smoke_current")
tab <- CreateTableOne(data = pheno, 
						vars = vars, 
						factorVars = cat)
tab_mat <- print(tab, printToggle = F, noSpaces = T, showAllLevels = T)
kable(tab_mat, format = "html") |>
	kable_styling(bootstrap_options = c("striped", "hover", "condensed"), full_width = FALSE)

## ----pheno.cross.tab -------------------------------------------------------------
# get frequencies known from our clinical records
pheno |>
	count(smoke_current, female) |>
	mutate(perc = round((n/nrow(pheno))*100, 1))|>
	kable(format = "html") |>
		kable_styling(bootstrap_options = c("striped", "hover", "condensed"), full_width = FALSE)

## # expect frequencies from clinical recs
##   smoke_current female   n perc
## 1             0      0 157 51.1
## 2             0      1  86 28.0
## 3             1      0  36 11.7
## 4             1      1  17  5.5
## 5            NA      0   6  2.0
## 6            NA      1   5  1.6

## ----load.qc.objects--------------------------------------------------------
qc.objects <- eval.ret("qc.objects")

## ----slide -------------------------------------------------------------
# make a data frame of relevant variables that have been extracted from 
# the slide information for the DNAm arrays themselves
qc  <- data.frame(
		sample_name = names(qc.objects),
		female = sign(sapply(qc.objects, 
			function(sample) sample$predicted.sex)=="F")
				)

slide <- 
	pheno |>
		select(sample_name,hannum, horvath, cg05575921)|>
		inner_join(qc, by = c("sample_name"))

## ----ahrr.dist -------------------------------------------------------------
# check the ahrr distribution
# looks like 0.55 is a a natural cutoff
slide |> 
	ggplot(aes(x=cg05575921)) + 
		geom_histogram()


## ----smoke.var -------------------------------------------------------------
# make a current smoking threshold based on dist observed above
slide$smoke_current <- sign(slide$cg05575921 < 0.55)

## ----slide.univariate -------------------------------------------------------------
cat <- vars <- c("female", "smoke_current")
tab <- CreateTableOne(data = slide, 
						vars = vars, 
						factorVars = cat)
tab_mat <- print(tab, printToggle = F, noSpaces = T, showAllLevels = T)
kable(tab_mat, format = "html") |>
	kable_styling(bootstrap_options = c("striped", "hover", "condensed"), full_width = FALSE)

## ----slide.cross.tab -------------------------------------------------------------
# get frequencies known from our clinical records
slide |>
	count(smoke_current, female) |>
	mutate(perc = round((n/nrow(slide))*100, 1)) |>
	kable(format = "html") |>
		kable_styling(bootstrap_options = c("striped", "hover", "condensed"), full_width = FALSE)

