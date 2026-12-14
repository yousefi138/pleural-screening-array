## ----globals -------------------------------------------------------------
packages <- c("eval.save", "knitr", "ggplot2", "dplyr") 
lapply(packages, require, character.only=T)

# set dirs  
dir <- paths
eval.save.dir(dir$cache)

## ----load.data -------------------------------------------------------------
pheno <- eval.ret("pheno") 
ret <- eval.ret("ret")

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

