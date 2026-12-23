% SPDX-License-Identifier: MIT
\NeedsTeXFormat{LaTeX2e}[2021-06-01]
\ProvidesClass{cmeexam}[2026/12/23 v0.4.0 Chinese mathematics exam]
\RequirePackage{iftex}
\RequireLuaTeX
\DeclareOption*{\PassOptionsToClass{\CurrentOption}{ctexart}}
\ProcessOptions\relax
\LoadClass[UTF8,fontset=none]{ctexart}
\defaultCJKfontfeatures{Renderer=HarfBuzz}
\ctexset{fontset=fandol}
\RequirePackage{cme-exam}
\endinput
