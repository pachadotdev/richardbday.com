#!/usr/bin/env bash
set -euo pipefail

OUTDIR_DEFAULT="documents"
DIR="matthewfabb.com/richardbday/current"
FAILURES_FILE="matthewfabb.com/unprotected_failures.txt"

# Passwords to try (order matters)
PASSWORDS=("studyhard" "livewell")

# When set to 'true', replace the original PDF with the unlocked copy
# (this will overwrite the original). Set to 'false' to keep both files.
REPLACE_ORIGINALS=true

set +u
mkdir -p "$OUTDIR_DEFAULT"
> "$FAILURES_FILE"

echo "Searching for PDF files under: $DIR"

count_total=0
count_unencrypted=0
count_ok=0
count_fail=0

while IFS= read -r -d '' pdf; do
	count_total=$((count_total + 1))
	printf '\nProcessing: %s\n' "$pdf"
	printf '  -> checking encryption info...\n'
	# show brief encryption metadata for debugging
	qpdf --show-encryption "$pdf" 2>&1 | sed -n '1,6p' | sed 's/^/     /'

	# Check whether the file is encrypted
	if qpdf --show-encryption "$pdf" 2>&1 | grep -iq "file is not encrypted"; then
		echo "  - already unencrypted"
		count_unencrypted=$((count_unencrypted + 1))
		continue
	fi

	# Try each password in order
	unlocked=""
	for pw in "${PASSWORDS[@]}"; do
		printf '    trying password: %s\n' "$pw"
		tmp="${pdf}.unlocked.$$"
		if qpdf --password="$pw" --decrypt "$pdf" "$tmp" >/dev/null 2>&1; then
			# Write unlocked copy next to the original (non-destructive)
			out="${pdf%.*}_unlocked.pdf"
			mv -f "$tmp" "$out"
			printf '    -> unlocked with password: %s -> %s\n' "$pw" "$out"
			# Optionally replace the original file with the unlocked copy
			if [ "$REPLACE_ORIGINALS" = "true" ]; then
				printf '    -> replacing original with unlocked copy: %s -> %s\n' "$out" "$pdf"
				if cp -f "$out" "$pdf"; then
					rm -f "$out" >/dev/null 2>&1 || true
					printf '    -> replacement complete\n'
				else
					printf '    -> replacement failed, leaving unlocked copy in place\n'
				fi
			fi
			unlocked="$pw"
			count_ok=$((count_ok + 1))
			break
		else
			printf '    -> password %s failed\n' "$pw"
			rm -f "$tmp" >/dev/null 2>&1 || true
		fi
	done

	if [ -z "$unlocked" ]; then
		echo "  - FAILED to unlock"
		echo "$pdf" >> "$FAILURES_FILE"
		count_fail=$((count_fail + 1))
	fi

done < <(find "$DIR" -type f -iname '*.pdf' -print0)

echo "\nSummary:"
echo "  Total PDFs processed: $count_total"
echo "  Already unencrypted: $count_unencrypted"
echo "  Successfully unlocked: $count_ok"
echo "  Failed to unlock: $count_fail"

if [ $count_fail -gt 0 ]; then
	echo "Failed files listed in: $FAILURES_FILE"
else
	rm -f "$FAILURES_FILE" >/dev/null 2>&1 || true
	echo "No failures, $FAILURES_FILE removed"
fi

exit 0
