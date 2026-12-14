# mpc.m4
#
# Copyright (C) 2008, 2009, 2010, 2011, 2012, 2014, 2018, 2023, 2024 INRIA
#
# This file is part of GNU MPC.
#
# GNU MPC is free software; you can redistribute it and/or modify it under
# the terms of the GNU Lesser General Public License as published by the
# Free Software Foundation; either version 3 of the License, or (at your
# option) any later version.
#
# GNU MPC is distributed in the hope that it will be useful, but WITHOUT ANY
# WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
# FOR A PARTICULAR PURPOSE. See the GNU Lesser General Public License for
# more details.
#
# You should have received a copy of the GNU Lesser General Public License
# along with this program. If not, see http://www.gnu.org/licenses/ .


#
# SYNOPSIS
#
#
# MPC_COMPLEX_H
#
# DESCRIPTION
#
# Check whether complex.h is usable; if yes, define MPC_HAVE_COMPLEX_H.
#
AC_DEFUN([MPC_COMPLEX_H], [
   AC_CHECK_HEADER(
      [complex.h],
      [
         AC_SEARCH_LIBS([creal], [m])
#           needed on Solaris
         AC_MSG_CHECKING([whether creal, cimag and I can be used])
         AC_LINK_IFELSE(
            [AC_LANG_PROGRAM(
               [[#include <complex.h>]],
               [[
#ifdef _MSC_VER
   _Dcomplex x = 1.0 + 2.0 * I; return (creal (x) + cimag (x));
#else
   complex double x = 1.0 + 2.0 * I; return (creal (x) + cimag (x));
#endif
               ]]
            )],
            [
               AC_MSG_RESULT([yes])
               AC_SUBST([MPC_HAVE_COMPLEX_H], [1])
            ],
            [
               AC_MSG_RESULT([no, build without support for C complex numbers])
               AC_SUBST([MPC_HAVE_COMPLEX_H], [0])
            ]
         )
      ],
      [
         AC_MSG_RESULT([no, build without support for C complex numbers])
         AC_SUBST([MPC_HAVE_COMPLEX_H], [0])
      ]
   )
])


#
# SYNOPSIS
#
#
# MPC_GMP_CC_CFLAGS
#
# DESCRIPTION
#
# Checks if CC and CFLAGS can be extracted from gmp.h
# essentially copied from mpfr
#
AC_DEFUN([MPC_GMP_CC_CFLAGS], [
   AC_MSG_CHECKING(for CC and CFLAGS in gmp.h)
   GMP_CC=
   GMP_CFLAGS=
   # Probe both GMP values before AC_PROG_CC, using one successful CPP run.
   for cpp in "$CPP" cpp "gcc -E" /lib/cpp "cc -E" "c99 -E"
   do
      test -n "$cpp" || continue
      echo '#include "gmp.h"' > conftest.c
      echo 'WHP_GMP_CC __GMP_CC' >> conftest.c
      echo 'WHP_GMP_CFLAGS __GMP_CFLAGS' >> conftest.c
      $cpp $CPPFLAGS conftest.c > conftest.txt 2>/dev/null || continue
      $EGREP -q '^WHP_GMP_CC ' conftest.txt || continue
      $EGREP -q '^WHP_GMP_CFLAGS ' conftest.txt || continue
      candidate_cc=$($SED -n '/^WHP_GMP_CC /{
         s/^WHP_GMP_CC *//
         s/ *" *//g
         p
      }' conftest.txt) || continue
      candidate_cflags=$($SED -n '/^WHP_GMP_CFLAGS /{
         s/^WHP_GMP_CFLAGS *//
         s/ *" *//g
         p
      }' conftest.txt) || continue
      test -n "$candidate_cc" &&
         test "x$candidate_cc" != x__GMP_CC &&
         test "x$candidate_cflags" != x__GMP_CFLAGS || continue
      GMP_CC=$candidate_cc
      GMP_CFLAGS=$candidate_cflags
      break
   done

   if test -z "$GMP_CC$GMP_CFLAGS" ; then
      AC_MSG_RESULT(no)
   else
      AC_MSG_RESULT(yes [CC=$GMP_CC CFLAGS=$GMP_CFLAGS])
      # Check for validity of CC and CFLAGS obtained from gmp.h
      AC_MSG_CHECKING(for CC=$GMP_CC and CFLAGS=$GMP_CFLAGS)
      echo "int main (void) { return 0; }" > conftest.c
      if $GMP_CC $GMP_CFLAGS -o conftest conftest.c 2> /dev/null ; then
         AC_MSG_RESULT(yes)
         CC=$GMP_CC
         CFLAGS=$GMP_CFLAGS
      else
         AC_MSG_RESULT(no)
      fi
   fi

   rm -f conftest.c conftest.txt conftest conftest.exe conftest.o conftest.obj
])


#
# SYNOPSIS
#
#
# MPC_WINDOWS
#
# DESCRIPTION
#
# Additional checks on windows
# libtool requires "-no-undefined" for win32 dll
# It also disables the tests involving the linking with LIBGMP if DLL
#
AC_DEFUN([MPC_WINDOWS], [
   if test "$enable_shared" = yes; then
     MPC_LDFLAGS="$MPC_LDFLAGS -no-undefined"
     AC_MSG_CHECKING(for DLL/static gmp)
     AC_COMPILE_IFELSE([AC_LANG_PROGRAM([[
#include "gmp.h"
#if !__GMP_LIBGMP_DLL
#error
error
#endif
     ]], [[]])],[AC_MSG_RESULT(DLL)],[
  AC_MSG_RESULT(static)
  AC_MSG_ERROR([gmp is not available as a DLL: use --enable-static --disable-shared]) ])
     AC_MSG_CHECKING(for DLL/static mpfr)
     AC_COMPILE_IFELSE([AC_LANG_PROGRAM([[
#include "mpfr.h"
#if !__GMP_LIBGMP_DLL
#error
error
#endif
     ]], [[]])],[AC_MSG_RESULT(DLL)],[
  AC_MSG_RESULT(static)
  AC_MSG_ERROR([mpfr is not available as a DLL: use --enable-static --disable-shared]) ])
   else
     AC_COMPILE_IFELSE([AC_LANG_PROGRAM([[
#include "gmp.h"
#if __GMP_LIBGMP_DLL
#error
error
#endif
     ]], [[]])],[AC_MSG_RESULT(static)],[
  AC_MSG_RESULT(DLL)
  AC_MSG_ERROR([gmp is only available as a DLL: use --disable-static --enable-shared]) ])
  fi
  ;;
])


#
# SYNOPSIS
#
#
# MPC_GITVERSION
#
# DESCRIPTION
#
# If current version string contains "dev", substitutes the short git hash
# into GITVERSION
#
AC_DEFUN([MPC_GITVERSION], [
   AC_SUBST([GITVERSION], [])
   AS_CASE([$VERSION], [*dev*], [
      dnl Do not let Git discover an enclosing repository for an export.
      AS_IF([test -d "$srcdir/.git" || test -f "$srcdir/.git"], [
         AC_PATH_PROG([GIT], [git])
         AS_IF([test -n "$GIT"], [
            AC_MSG_CHECKING([for current git version])
            AS_IF([GITVERSION=$("$GIT" -C "$srcdir" rev-parse --short HEAD 2>/dev/null)],
               [AC_MSG_RESULT([$GITVERSION])],
               [GITVERSION=
                AC_MSG_RESULT([unavailable])])
         ])
      ])
   ])
])
