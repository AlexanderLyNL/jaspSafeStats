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
	info: qsTr("The savi ANCOVA tests whether the group means are equal, adjusted for covariates. Without covariates it is a one-way ANOVA. It is a safe anytime-valid test: its e-value can be monitored while the data come in, and the study can be stopped or continued at any moment without inflating the type I error.") + "\n" +
		"## " + qsTr("How to use") + "\n" +
		"1. " + qsTr("Design: the analysis opens with a default design. Adapt the minimal effect size and the type I error before the data are seen. The design can be saved as the preregistration under Advanced Design Options.") + "\n" +
		"2. " + qsTr("Test: assign the dependent variable, the fixed factor and, if any, the covariates. The e-value is computed with the design, and can be recomputed whenever new data are added.") + "\n" +
		"## " + qsTr("Assumptions") + "\n" +
		"- " + qsTr("The residuals are normally distributed, with the same variance in every group.") + "\n" +
		"- " + qsTr("The effect of a covariate on the dependent variable is the same in every group: the model has no interactions.")

	plotHeight: 300
	plotWidth:  480

	VariablesForm
	{
		infoLabel: qsTr("Input")
		preferredHeight: 300 * preferencesModel.uiScale
		AvailableVariablesList { name: "allVariablesList" }
		AssignedVariablesList { name: "dependent"; title: qsTr("Dependent Variable"); info: qsTr("The variable of interest."); allowedColumns: ["scale"]; singleVariable: true; minNumericLevels: 2 }
		AssignedVariablesList { name: "fixedFactor"; title: qsTr("Fixed Factor"); info: qsTr("The variable that defines the groups."); allowedColumns: ["nominal"]; singleVariable: true; minLevels: 2 }
		AssignedVariablesList { name: "covariates"; title: qsTr("Covariates"); info: qsTr("The variables to adjust the group means for. They enter the model as main effects only."); allowedColumns: ["scale"]; minNumericLevels: 2 }
	}

	Common.SaviDesignOneWay { enabled: !advancedDesign.loadsDesign }

	Group
	{
		title: qsTr("Test")
		CheckBox
		{
			name: "estimates"; label: qsTr("Mean differences"); checked: true
			info: qsTr("The mean differences between the groups, adjusted for the covariates, with their confidence sequences. The intervals are the projections of the confidence ellipsoid of the test: they hold simultaneously for all differences and at any sample size.")

			RadioButtonGroup
			{
				name: "differences"
				RadioButton
				{
					value: "reference"; label: qsTr("With a reference group"); checked: true
					info: qsTr("The differences of the other groups with the reference group.")
					childrenOnSameRow: true
					DropDown
					{
						name: "referenceGroup"
						info: qsTr("The reference group. By default the first group of the fixed factor.")
						addEmptyValue: true
						placeholderText: qsTr("First group")
						source: [ { name: "fixedFactor", use: "levels" } ]
					}
				}
				RadioButton
				{
					value: "pairwise"; label: qsTr("All pairwise differences")
					info: qsTr("Every pair of groups once, listed per group.")
				}
			}
			CIField
			{
				name: "confidenceSequenceLevel"; label: qsTr("Confidence sequence")
				info: qsTr("The coverage of the confidence sequences.")
			}
		}
		CheckBox { name: "descriptives"; label: qsTr("Descriptives"); info: qsTr("Sample size, mean and standard deviation per group.") }
	}

	Group
	{
		title: qsTr("Plots")
		CheckBox
		{
			name: "eValuePlot"; label: qsTr("E-value sequence")
			info: qsTr("The e-value after each observation, in the order of the rows of the data.")
		}
	}

	Common.SaviDesignAdvanced { id: advancedDesign; hasSimulations: false }
}
