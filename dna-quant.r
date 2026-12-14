## ----globals -------------------------------------------------------------
packages <- c("eval.save", "dplyr", "readxl","purrr")
lapply(packages, require, character.only=T)

dir <- paths

if(!dir.exists(dir$cache)) dir.create(dir$cache)
eval.save.dir(dir$cache)

## ----define inputs------------------------------------------
file <- list()
file$quant <- file.path(dir$data, "Manifest Methylation_Array_UCL.xlsx")
file$samplesheet <- file.path(dir$release, "pleural-screening-samplesheet.csv")

## ----read.quant -------------------------------------------------------------

# read in the sheet-per-plate data that has Karen Ho's quant info
read_manifest_sheet <- function(sheet, path, marker = "Sample name/ID") {
  # read without headers so we can locate the header row
  raw <- read_excel(path, sheet = sheet, col_names = FALSE,
                    col_types = "text", .name_repair = "minimal")

  # first row where column 1 matches the marker (trimmed, case-insensitive)
  hdr <- which(
    trimws(tolower(as.character(raw[[1]]))) == tolower(marker)
  )[1]

  if (is.na(hdr)) {
    warning("Marker '", marker, "' not found in first column of sheet: ", sheet)
    return(NULL)
  }

  # re-read, skipping everything above the header row
  read_excel(path, sheet = sheet, skip = hdr - 1) |>
    mutate(source_sheet = sheet, .before = 1)
}

sheets <- excel_sheets(file$quant)[1:4]

raw <- map(sheets, read_manifest_sheet, path = file$quant) |>
	compact() |>
	bind_rows() 
colnames(raw) <- colnames(raw) |>
					tolower() |>
					make.names()

raw <- raw |>
			mutate(dna_ng = conc..ng.ul. * volume.submitted..ul.) |>
			mutate(expected_ng = sign(!dna_ng<50)) |>
			rename(pid = sample.name.id) |>
			filter(!is.na(pid))

## ----samplesheet --------------------------------------------------------
# read in the samplesheet info generated from the qc
samplesheet <- as.data.frame(data.table::fread(file$samplesheet))
colnames(samplesheet) <- colnames(samplesheet) |>
                make.names()|>
                tolower()
samplesheet <- samplesheet |> 
				select(pid, sample_name, source_file)

## ----error -------------------------------------------------------------
## deal with two pid errors from the quant file
table(raw$pid %in% samplesheet$pid)
bad <- which(!raw$pid %in% samplesheet$pid)
raw$pid[bad]

# Was 'c1615MR' should be 'C1615MR'
err <- grep("1615MR", raw$pid)
raw$pid[err] 
raw$pid[err] <- "C1615MR"
raw$pid[err] 

# Was 'C1520JB' should be "C1520 JB"
err <- grep("C1520", raw$pid)
raw$pid[err] 
raw$pid[err] <- "C1520 JB"
raw$pid[err] 

table(raw$pid %in% samplesheet$pid)

## ----merge -------------------------------------------------------------

eval.save({
	quant <- 
		samplesheet |>
			inner_join(raw, by = c("pid"))
}, "quant", redo=F)
quant <- eval.ret("quant")


