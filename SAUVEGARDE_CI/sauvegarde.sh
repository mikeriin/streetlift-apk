#!/bin/bash
# Sauvegarde du lot KM8 sur cp-sauvegardes/KM8 (PIPELINE_CP.md § 9.3) :
# arbre de travail de kt-moteurs (fichiers suivis et nouveaux non ignorés),
# SANS .github/, plus SAUVEGARDE.md à la racine. Aucun workflow ne part.
#   sauvegarde.sh "<étape>"
set -e
S=/tmp/claude-1000/s/391149971556/scratchpad
W=/home/gutierres-gael/dev/kt-moteurs
cd "$W"
export GIT_INDEX_FILE=$S/index_sauvegarde
rm -f "$GIT_INDEX_FILE"
git read-tree HEAD
git add -A
git rm -r -q --cached --ignore-unmatch .github > /dev/null
blob=$(git hash-object -w "$S/SAUVEGARDE.md")
git update-index --add --cacheinfo 100644,"$blob",SAUVEGARDE.md
for d in ci ci_final; do
  for f in "$S/$d"/*; do
    [ -f "$f" ] || continue
    b=$(git hash-object -w "$f")
    git update-index --add --cacheinfo 100644,"$b","SAUVEGARDE_CI/$d/$(basename "$f")"
  done
done
for f in ci_arbre.sh sauvegarde.sh km8_rupture.py LIVRAISON_KM8.md; do
  [ -f "$S/$f" ] && git update-index --add --cacheinfo 100644,"$(git hash-object -w "$S/$f")","SAUVEGARDE_CI/$f"
done
tree=$(git write-tree)
unset GIT_INDEX_FILE
parent=""
if git ls-remote --exit-code origin refs/heads/cp-sauvegardes/KM8 > /dev/null 2>&1; then
  git fetch -q origin cp-sauvegardes/KM8
  parent="-p FETCH_HEAD"
fi
c=$(git commit-tree "$tree" $parent -m "Sauvegarde KM8 : $1")
git push -q origin "$c:refs/heads/cp-sauvegardes/KM8"
echo "sauvegarde $c ($1)"
