#!/bin/bash
# Lot KM8 : pose l'arbre de travail de kt-moteurs (fichiers suivis et nouveaux non ignorés) + fichiers DEV du
# contrôle + workflow de contrôle sur claude/ci-cp-<voie> (méthode docs/CI_PISTES.md : commit-tree, avance rapide).
#   ci_arbre.sh <a|b> "<message>"
set -e
S=/tmp/claude-1000/s/391149971556/scratchpad
D=$S/ci
W=/home/gutierres-gael/dev/kt-moteurs
cd "$W"
export GIT_INDEX_FILE=$S/index_ci
rm -f "$GIT_INDEX_FILE"
git read-tree HEAD
git add -A
for f in DEV_KM8.sh DEV_PARTS DEV_ASSEMBLER.sh DEV_km8_reculs.py DEV_params_1_0_9.json; do
  blob=$(git hash-object -w "$D/$f")
  git update-index --add --cacheinfo 100644,"$blob","$f"
done
blob=$(git hash-object -w "$D/ci-paquets.yml")
git update-index --add --cacheinfo 100644,"$blob",.github/workflows/ci-paquets.yml
tree=$(git write-tree)
unset GIT_INDEX_FILE
git fetch -q origin "claude/ci-cp-$1"
c=$(git commit-tree "$tree" -p FETCH_HEAD -m "$2")
git push -q origin "$c:refs/heads/claude/ci-cp-$1"
echo "contrôle $c sur claude/ci-cp-$1"
