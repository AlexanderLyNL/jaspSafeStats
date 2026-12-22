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
	info: qsTr("The savi meta-analysis combines the summary statistics of studies into one meta e-value. It is anytime-valid: it can be updated whenever a new study becomes available, and stopped or continued at any moment without inflating the type I error.") + "\n" +
		"## " + qsTr("How to use") + "\n" +
		"1. " + qsTr("Design: the analysis opens with a default design. Adapt the minimal effect size and the type I errors before the data are seen.") + "\n" +
		"2. " + qsTr("Data: one row per study, in the order in which the studies became available. Choose the measure and assign its columns.") + "\n" +
		"## " + qsTr("Measures") + "\n" +
		"- " + qsTr("Effect sizes with standard errors: each study is analysed with a z-test. The minimal effect size is on the scale of the effect sizes.") + "\n" +
		"- " + qsTr("Correlations: analysed with a z-test on the scale of Fisher's z. The minimal effect size is a correlation.") + "\n" +
		"- " + qsTr("Mean differences and means: each study is analysed with a t-test. The minimal effect size is standardised.")

	plotHeight: 400
	plotWidth:  530

	DropDown
	{
		id: measure
		name: "measure"
		label: qsTr("Measure")
		info: qsTr("The summary statistics that are available per study.")
		values:
		[
			{ label: qsTr("Effect sizes with standard errors"),			value: "GEN" },
			{ label: qsTr("Correlations"),									value: "ZCOR" },
			{ label: qsTr("Mean differences (two groups per study)"),		value: "MD" },
			{ label: qsTr("Means (one group per study)"),					value: "MN" }
		]
	}

	VariablesForm
	{
		infoLabel: qsTr("Input")
		preferredHeight: 380 * preferencesModel.uiScale
		AvailableVariablesList { name: "allVariablesList" }
		AssignedVariablesList { name: "effectSize"; title: qsTr("Effect Size"); info: qsTr("The estimate of each study."); allowedColumns: ["scale"]; singleVariable: true; visible: measure.value === "GEN" }
		AssignedVariablesList { name: "standardError"; title: qsTr("Effect Size Standard Error"); info: qsTr("The standard error of the estimate of each study."); allowedColumns: ["scale"]; singleVariable: true; visible: measure.value === "GEN" }
		AssignedVariablesList { name: "correlation"; title: qsTr("Correlation"); info: qsTr("The sample correlation of each study."); allowedColumns: ["scale"]; singleVariable: true; visible: measure.value === "ZCOR" }
		AssignedVariablesList { name: "mean1"; title: measure.value === "MD" ? qsTr("Mean Group 1") : qsTr("Mean"); info: qsTr("The mean of the (first) group of each study."); allowedColumns: ["scale"]; singleVariable: true; visible: measure.value === "MD" || measure.value === "MN" }
		AssignedVariablesList { name: "sd1"; title: measure.value === "MD" ? qsTr("SD Group 1") : qsTr("SD"); info: qsTr("The standard deviation of the (first) group of each study."); allowedColumns: ["scale"]; singleVariable: true; visible: measure.value === "MD" || measure.value === "MN" }
		AssignedVariablesList { name: "sampleSize1"; title: measure.value === "MD" ? qsTr("N Group 1") : (measure.value === "GEN" ? qsTr("N (optional)") : qsTr("N")); info: qsTr("The sample size of the (first) group of each study. For effect sizes with standard errors it is only reported."); allowedColumns: ["scale"]; singleVariable: true }
		AssignedVariablesList { name: "mean2"; title: qsTr("Mean Group 2"); info: qsTr("The mean of the second group of each study."); allowedColumns: ["scale"]; singleVariable: true; visible: measure.value === "MD" }
		AssignedVariablesList { name: "sd2"; title: qsTr("SD Group 2"); info: qsTr("The standard deviation of the second group of each study."); allowedColumns: ["scale"]; singleVariable: true; visible: measure.value === "MD" }
		AssignedVariablesList { name: "sampleSize2"; title: qsTr("N Group 2"); info: qsTr("The sample size of the second group of each study."); allowedColumns: ["scale"]; singleVariable: true; visible: measure.value === "MD" }
		AssignedVariablesList { name: "studyLabel"; title: qsTr("Study Labels"); info: qsTr("The names of the studies. Optional."); allowedColumns: ["nominal"]; singleVariable: true }
	}

	Common.SaviDesignMeta
	{
		enabled: !advancedDesign.loadsDesign
		effectSizeLabel: measure.value === "ZCOR" ? qsTr("Minimal correlation ρ") : (measure.value === "GEN" ? qsTr("Minimal effect size") : qsTr("Minimal effect size δ"))
		effectSizeInfo: measure.value === "ZCOR" ? qsTr("The smallest correlation that is of interest.") : (measure.value === "GEN" ? qsTr("The smallest effect that is of interest, on the scale of the effect sizes.") : qsTr("The smallest standardised mean (difference) that is of interest."))
		effectSizeMax: measure.value === "ZCOR" ? 0.999 : 10
	}

	Group
	{
		title: qsTr("Meta-analysis")
		RadioButtonGroup
		{
			name: "method"
			title: qsTr("Method")
			info: qsTr("How the studies are combined. To be chosen before the data are seen.")
			RadioButton { value: "product"; label: qsTr("Product of the e-values of the studies"); checked: true; info: qsTr("Does well when the effects differ between studies, in size or in sign.") }
			RadioButton { value: "CE"; label: qsTr("Common effect"); info: qsTr("The e-value of the inverse-variance weighted estimate. Does well when the studies share one effect.") }
		}
		CheckBox { name: "studiesTable"; label: qsTr("Table of the studies"); checked: true; info: qsTr("Per study its estimate and e-value, and the meta e-value up to and including that study.") }
		CIField
		{
			name: "confidenceSequenceLevel"; label: qsTr("Confidence sequence")
			info: qsTr("The coverage of the confidence sequence of the effect. Available for effect sizes with standard errors and for correlations.")
			visible: measure.value === "GEN" || measure.value === "ZCOR"
		}
	}

	Group
	{
		title: qsTr("Plots")
		CheckBox { name: "eValuePlot"; label: qsTr("Meta e-value sequence"); checked: true; info: qsTr("The meta e-value after each study.") }
		CheckBox
		{
			name: "confidenceSequencePlot"; label: qsTr("Confidence sequence")
			info: qsTr("The confidence interval of the effect after each study.")
			visible: measure.value === "GEN" || measure.value === "ZCOR"
		}
	}

	Common.SaviDesignAdvanced { id: advancedDesign; hasSimulations: false; hasEType: true }
}
