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
	info: qsTr("The savi meta-analysis of individual participant data analyses the participants of several sites, or studies, while they come in. Each site has its own e-value, and the meta e-value is their product. It is anytime-valid: it can be recomputed whenever participants are added, and stopped or continued at any moment without inflating the type I error.") + "\n" +
		"## " + qsTr("How to use") + "\n" +
		"1. " + qsTr("Design: the analysis opens with a default design. Adapt the minimal effect size and the type I errors before the data are seen.") + "\n" +
		"2. " + qsTr("Data: one row per participant, in the order of arrival, or with a variable that gives that order. Assign the dependent variable and the site.") + "\n" +
		"## " + qsTr("The test of a site") + "\n" +
		"- " + qsTr("Without a grouping variable: a one-sample t-test.") + "\n" +
		"- " + qsTr("With a grouping variable of two groups: a two-sample t-test.") + "\n" +
		"- " + qsTr("With more groups, or with covariates: a one-way analysis of (co)variance, without interactions.") + "\n" +
		qsTr("With a known standard deviation the t-tests are z-tests.")

	plotHeight: 400
	plotWidth:  530

	VariablesForm
	{
		infoLabel: qsTr("Input")
		preferredHeight: 380 * preferencesModel.uiScale
		AvailableVariablesList { name: "allVariablesList" }
		AssignedVariablesList { name: "dependent"; title: qsTr("Dependent Variable"); info: qsTr("The variable of interest."); allowedColumns: ["scale"]; singleVariable: true }
		AssignedVariablesList { name: "site"; title: qsTr("Site"); info: qsTr("The site, or study, of each participant."); allowedColumns: ["nominal"]; singleVariable: true }
		AssignedVariablesList { name: "groupingVariable"; title: qsTr("Grouping Variable"); info: qsTr("The variable that defines the groups. Optional: without it each site is analysed with a one-sample test."); allowedColumns: ["nominal"]; singleVariable: true; minLevels: 2 }
		AssignedVariablesList { name: "covariates"; title: qsTr("Covariates"); info: qsTr("The variables to adjust the group means for. They enter the model as main effects only."); allowedColumns: ["scale"] }
		AssignedVariablesList { name: "arrivalOrder"; title: qsTr("Order of Arrival"); info: qsTr("A variable by which the participants are put in order of arrival, for instance a date or a counter. Optional: without it the order of the rows is used."); allowedColumns: ["scale", "ordinal"]; singleVariable: true }
	}

	Common.SaviDesignMeta
	{
		enabled: !advancedDesign.loadsDesign
		alphaMetaDefault: 0.000125
	}

	Group
	{
		title: qsTr("Site")
		CheckBox
		{
			name: "sigmaKnown"
			label: qsTr("Known standard deviation σ")
			info: qsTr("If the population standard deviation is known, the sites are analysed with a z-test instead of a t-test.")
			childrenOnSameRow: true
			DoubleField { name: "sigma"; defaultValue: 1; min: 0.0001; decimals: 4 }
		}
		RadioButtonGroup
		{
			name: "minimalEffectSizeRule"
			title: qsTr("With more than two groups, the minimal effect size holds for")
			info: qsTr("Only used for the analysis of (co)variance, see the help file of designSaviAnova in safestats.")
			RadioButton { value: "oneGroup"; label: qsTr("One group that differs from the others"); checked: true }
			RadioButton { value: "leastFavourable"; label: qsTr("Any two groups (least favourable)") }
		}
	}

	Group
	{
		title: qsTr("Stopping")
		CheckBox
		{
			name: "metaStop"; label: qsTr("Stop at the level of the meta-analysis"); checked: true
			info: qsTr("The analysis stops as soon as the meta e-value or the meta e-relevance crosses its threshold: later participants are not used. If unchecked all participants are used.")
		}
		CheckBox
		{
			name: "siteStop"; label: qsTr("Sites stop at their own threshold")
			info: qsTr("A site stops as soon as its own e-value or e-relevance crosses the threshold of a study: its later participants are not used.")
		}
		CheckBox { name: "sitesTable"; label: qsTr("Table of the sites"); checked: true; info: qsTr("Per site the number of participants used and its e-value.") }
	}

	Group
	{
		title: qsTr("Plots")
		CheckBox { name: "eValuePlot"; label: qsTr("E-value sequences"); checked: true; info: qsTr("The meta e-value and the e-values of the sites while the participants come in.") }
	}

	Common.SaviDesignAdvanced { id: advancedDesign; hasSimulations: false; hasEType: true }
}
