//
// Copyright (C) 2013-2026 University of Amsterdam
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as
// published by the Free Software Foundation, either version 3 of the
// License, or (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public
// License along with this program.  If not, see
// <http://www.gnu.org/licenses/>.
//
import QtQuick
import QtQuick.Layouts
import JASP
import JASP.Controls
import "./common" as Common

Form
{
	info: qsTr("The savi independent samples t-test is a safe anytime-valid test: its e-value can be monitored while the data come in, and the study can be stopped or continued at any moment without inflating the type I error.") + "\n" +
		"## " + qsTr("How to use") + "\n" +
		"1. " + qsTr("Design: the analysis opens with a default design. Adapt the minimal effect size, the power and the type I error before the data are seen. The design can be saved as the preregistration under Advanced Design Options.") + "\n" +
		"2. " + qsTr("Test: assign the variables. The e-value is computed with the design, and can be recomputed whenever new data are added.")

	plotHeight: 300
	plotWidth:  480

	VariablesForm
	{
		infoLabel: qsTr("Input")
		preferredHeight: jaspTheme.smallDefaultVariablesFormHeight
		AvailableVariablesList { name: "allVariablesList" }
		AssignedVariablesList { name: "dependent"; title: qsTr("Dependent Variables"); info: qsTr("The dependent variables."); allowedColumns: ["scale"]; minNumericLevels: 2 }
		AssignedVariablesList { name: "group"; title: qsTr("Grouping Variable"); info: qsTr("The variable that defines the two groups."); allowedColumns: ["nominal"]; singleVariable: true; minLevels: 2; maxLevels: 2 }
	}

	Common.SaviDesign { twoSamples: true; enabled: !advancedDesign.loadsDesign }

	Group
	{
		title: qsTr("Test")
		CheckBox { name: "equalVariances"; label: qsTr("Assume equal variances"); checked: true; info: qsTr("If unchecked the Welch version of the t-test is used.") }
		CheckBox
		{
			name: "confidenceSequence"; label: qsTr("Confidence sequence"); checked: true
			info: qsTr("An anytime-valid confidence interval for the mean (difference), shown in the table.")
			childrenOnSameRow: true
			CIField { name: "confidenceSequenceLevel" }
		}
		CheckBox { name: "descriptives"; label: qsTr("Descriptives"); info: qsTr("Sample size, mean and standard deviation.") }
	}

	Group
	{
		title: qsTr("Plots")
		CheckBox
		{
			name: "eValuePlot"; label: qsTr("E-value sequence")
			info: qsTr("The e-value after each observation, in the order of the rows of the data.")
		}
		CheckBox
		{
			name: "confidenceSequencePlot"; label: qsTr("Confidence sequence")
			info: qsTr("The confidence sequence after each observation, in the order of the rows of the data.")
		}
	}

	Common.SaviDesignAdvanced { id: advancedDesign }
}
