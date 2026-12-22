#
# Copyright (C) 2013-2026 University of Amsterdam
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 2 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.
#

saviTTestIndependentSamplesInternal <- function(jaspResults, dataset = NULL, options, ...) {
  .saviTTestMain(jaspResults, dataset, options, type = "independent")
}

# Note: JASP calls this function as long as hasWrappers is false in
# inst/Description.qml. Once the wrappers are generated, this function is
# replaced by the generated file R/saviTTestIndependentSamplesWrapper.R.
saviTTestIndependentSamples <- function(jaspResults, dataset = NULL, options, ...) {
  saviTTestIndependentSamplesInternal(jaspResults, dataset, options, ...)
}
