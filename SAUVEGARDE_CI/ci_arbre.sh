#!/bin/bash
# Lot KM8 : pose l'arbre de travail de kt-moteurs (fichiers suivis et nouveaux non ignorés) + fichiers DEV du
# contrôle + workflow de contrôle sur claude/ci-cp-<voie> (méthode docs/CI_PISTES.md : commit-tree, avance rapide).
#   ci_arbre.sh <a|b> "<message>" [dossier des fichiers DEV, ci par défaut]
set -e
S=/tmp/claude-1000/s/391149971556/scratchpad
D=$S/${3:-ci}
W=/home/gutierres-gael/dev/kt-moteurs
cd "$W"
export GIT_INDEX_FILE=$S/index_ci
rm -f "$GIT_INDEX_FILE"
git read-tree HEAD
git add -A
for p in "$D"/DEV_*; do
  f=$(basename "$p")
  blob=$(git hash-object -w "$p")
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
