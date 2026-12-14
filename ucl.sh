
outdir=/projects/MRC-IEU/research/projects/ieu3/p5/062/working/data/for_ucl
read -rs -p "Password: " pw; echo

for d in M2644_Karen_Ho_BatchedPlate M2644_Karen_Ho_P2 M2644_Karen_Ho_P3 M2644_Pilot_IDATs; do
    zip -rqe -P "$pw" "$outdir/$d.zip" "M2644/$d/"
done

unset pw



