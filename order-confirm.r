## ----globals -------------------------------------------------------------
packages <- c("eval.save", "dplyr") 
lapply(packages, require, character.only=T)

dir <- paths

if(!dir.exists(dir$cache)) dir.create(dir$cache)
eval.save.dir(dir$cache)

# output file
file <- list()
file$errors <- file.path(dir$output, "ucl-order-sex-mismatch-errors.csv")

## ----load.qc.objects--------------------------------------------------------
qc.objects <- eval.ret("qc.objects")

## ----extract slide info -------------------------------------------------------------
qc  <- data.frame(
		sample_name = names(qc.objects),
		female = sign(sapply(qc.objects, 
			function(sample) sample$predicted.sex)=="F"))

## ---- -------------------------------------------------------------
#file$samplesheet <- file.path(dir$release, "pleural-screening-samplesheet.clean.csv")
file$samplesheet <- file.path(dir$release, "pleural-screening-samplesheet.csv")
file$design <- file.path(dir$data,"pheno", "20251119-pleural-array-locations-with-ages.csv")

## ----load.data -------------------------------------------------------------

# read in design only to get the pid to sex linkage
design <- as.data.frame(data.table::fread(file$design)) |>
			dplyr::rename(pid = patient.id) |>
			select(pid, sex)

# read samplesheet to get pid to sample_name (i.e. sentrix) mapping extracted
# from the records ucl sent me 
samplesheet <- as.data.frame(data.table::fread(file$samplesheet))
colnames(samplesheet) <- colnames(samplesheet) |>
                make.names()|>
                tolower()
samplesheet <- samplesheet |> 
				select(pid, sample_name, source_file)

pheno <- 
 	design |>
		inner_join(samplesheet, by = c("pid")) |>
		mutate(female_records = sign(sex == "Female"))

## ----align qc -------------------------------------------------------------
qc <- qc[match(pheno$sample_name, qc$sample_name),]
stopifnot(identical(qc$sample_name, pheno$sample_name))

pheno$female_dnam <- qc$female 
## ---- -------------------------------------------------------------
# check for errors
pheno$sex_mismatch <- sign(pheno$female_dnam != pheno$female_records)
pheno$sex <- NULL

sum(pheno$sex_mismatch)
#[1] 137

data.table::fwrite(pheno,file = file$errors)