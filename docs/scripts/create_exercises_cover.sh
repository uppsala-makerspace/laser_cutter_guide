#!/bin/bash
# Create the cover
#
# Usage:
#
# ./create_exercises_cover.sh
#

build_folder=build

rm -rf build
mkdir build

if [ ! -d $build_folder ]; then 
  echo "Error: failed to create build folder"
  exit 1
fi

# Concatenate all markdown files, convert those to one PDF
#
# We are in the 'scripts' folder
#
cp ../misc/exercises_cover/* $build_folder
cat ../misc/exercises_cover/README.md > $build_folder/README.md

cp guide_style.theme $build_folder

cd "${build_folder}" || exit 41

# Make the title and subtitle big. The cover image is shrunk a bit,
# so that everything fits on one page.
# This LaTeX header is created here and only lives in the build folder.
cat > front_page_header.tex <<'EOF_HEADER'
\makeatletter
\renewcommand\section{\@startsection{section}{1}{\z@}%
  {-2ex \@plus -1ex \@minus -.2ex}%
  {1.5ex \@plus .2ex}%
  {\normalfont\fontsize{40}{48}\selectfont\bfseries\raggedright\hyphenpenalty=10000}}
\renewcommand\subsection{\@startsection{subsection}{2}{\z@}%
  {-2ex \@plus -1ex \@minus -.2ex}%
  {1.5ex \@plus .2ex}%
  {\normalfont\fontsize{40}{48}\selectfont\bfseries\raggedright\hyphenpenalty=10000}}
\def\maxheight{\ifdim\Gin@nat@height>0.5\textheight 0.5\textheight\else\Gin@nat@height\fi}
\makeatother
EOF_HEADER

# Table of Content
# Code has highlights following the tango color scheme
# Thinner margin of 0.5 inch
# Do not cut code blocks
#
# We are in the 'scripts/build' folder
#
pandoc README.md -o exercises_cover.pdf --highlight-style=guide_style.theme -V geometry:margin=0.5in --include-in-header=front_page_header.tex

cp exercises_cover.pdf ../../pdfs/exercises_cover.pdf
