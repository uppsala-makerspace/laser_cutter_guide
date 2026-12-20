#!/bin/bash
#
# Find the books that need to be built again,
# because something they use changed since the given commit.
#
# Usage, from the 'docs/scripts' folder:
#
#   ./find_books_to_build.sh [commit]
#
# Writes the book names, one per line, e.g.:
#
# - '1' for the book created by 'create_book_1.sh'
# - 'theory' for the book created by 'create_theory_book.sh'
#
# A book needs to be built again if one of these changed:
#
# - its book script, e.g. 'create_book_1.sh'
# - its cover script, if it has one, e.g. 'create_theory_cover.sh'
# - a folder that its book script or cover script copies from,
#   e.g. 'cp ../chapters/foreword/*.* $build_folder'
#   means that the book uses the 'docs/chapters/foreword/' folder
#
# All books are built if:
#
# - no commit is given, or the commit is unknown
# - another file in this 'docs/scripts' folder changed,
#   e.g. 'create_front_pages.sh' or the book style,
#   except for Markdown files such as the README
# - a folder that 'create_front_pages.sh' copies from changed
# - the 'Build PDFs' workflow changed

previous_commit=$1

all_book_scripts=$(find . -maxdepth 1 \( -name 'create_book_*.sh' -o -name 'create_*_book.sh' \) | sed 's#^\./##' | sort --version-sort)

# Converts a book script name to a book name,
# e.g. 'create_book_1.sh' becomes '1', 'create_theory_book.sh' becomes 'theory'
get_book_name() {
  local book_name
  book_name=$(basename "$1" .sh)
  book_name=${book_name#create_book_}
  book_name=${book_name#create_}
  echo "${book_name%_book}"
}

# Converts a book name to the name of its cover script,
# e.g. 'theory' becomes 'create_theory_cover.sh'
get_cover_script() {
  echo "create_$1_cover.sh"
}

# Shows the folders a script copies files from, e.g. from
# 'cp ../chapters/foreword/*.* $build_folder' this is 'docs/chapters/foreword/'.
# Lines that are commented out are ignored.
get_copied_folders() {
  grep --only-matching --extended-regexp '^cp \.\./[^ ]+/' "$1" | sed 's#^cp \.\./#docs/#'
}

show_all_books() {
  for book_script in ${all_book_scripts}; do
    get_book_name "${book_script}"
  done
}

if [ -z "${previous_commit}" ] || ! git cat-file -e "${previous_commit}^{commit}" 2>/dev/null; then
  show_all_books
  exit 0
fi

changed_files=$(git diff --name-only "${previous_commit}" HEAD -- "$(git rev-parse --show-toplevel)")

# The files used by all books
shared_files=("^\.github/workflows/build_pdfs\.yaml$")
for script_file in *; do
  if [ ! -f "${script_file}" ] || [[ "${script_file}" == *.md ]]; then
    continue
  fi
  is_book_file=false
  for book_script in ${all_book_scripts}; do
    if [ "${script_file}" == "${book_script}" ] || [ "${script_file}" == "$(get_cover_script "$(get_book_name "${book_script}")")" ]; then
      is_book_file=true
    fi
  done
  if [ "${is_book_file}" == false ]; then
    shared_files+=("^docs/scripts/${script_file}$")
  fi
done
if [ -f create_front_pages.sh ]; then
  for copied_folder in $(get_copied_folders create_front_pages.sh); do
    shared_files+=("^${copied_folder}")
  done
fi

for shared_file in "${shared_files[@]}"; do
  if echo "${changed_files}" | grep --quiet --extended-regexp "${shared_file}"; then
    show_all_books
    exit 0
  fi
done

for book_script in ${all_book_scripts}; do
  book_name=$(get_book_name "${book_script}")
  cover_script=$(get_cover_script "${book_name}")

  # The files of this book, as regular expressions
  book_files=("^docs/scripts/${book_script}$" "^docs/scripts/${cover_script}$")
  for script in "${book_script}" "${cover_script}"; do
    if [ -f "${script}" ]; then
      for copied_folder in $(get_copied_folders "${script}"); do
        book_files+=("^${copied_folder}")
      done
    fi
  done

  for book_file in "${book_files[@]}"; do
    if echo "${changed_files}" | grep --quiet --extended-regexp "${book_file}"; then
      echo "${book_name}"
      break
    fi
  done
done
