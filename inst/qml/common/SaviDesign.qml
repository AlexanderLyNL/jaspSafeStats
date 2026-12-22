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

// The design of a savi test: what is fixed before the data are seen. The
// defaults give a complete design, so that an analysis opens with one.
//
// The three scenarios are those of the help file of safestats::designSaviT:
//   1. Sample size:  given the minimal effect size (and the power)
//   2. Power:        given the minimal effect size and the sample size
//   3. Effect size:  given the sample size (and the power)
Group
{
	id: design
	title: qsTr("Design")
	columns: 2

	// Set by the form: whether there is a second group with its own sample size
	property bool twoSamples: false

	RadioButtonGroup
	{
		id: scenario
		name: "designScenario"
		title: qsTr("Plan for")
		info: qsTr("A design connects the minimal effect size, the sample size and the power. Two of them are given, and the third follows.")

		RadioButton
		{
			id: scenarioSampleSize
			value: "sampleSize"; label: qsTr("Sample size"); checked: true
            info: qsTr("Given the minimal effect size and the power, the sample size to plan for is computed. Without power only the E-variables are defined.")
		}
		RadioButton
		{
			id: scenarioPower
			value: "power"; label: qsTr("Power")
			info: qsTr("Given the minimal effect size and the planned sample size, the power is computed.")
		}
		RadioButton
		{
			id: scenarioEffectSize
			value: "effectSize"; label: qsTr("Minimal effect size")
            info: qsTr("Given the planned sample size and the power, the smallest effect size that can be detected is computed. Without power only the E-variables are defined.")
		}
	}

	Group
	{
		DoubleField
		{
			name: "minimalEffectSize"
			label: qsTr("Minimal effect size δ")
			info: qsTr("The smallest standardised effect size (Cohen's d) that is of interest.")
			defaultValue: 0.5; min: 0.01; max: 10; decimals: 3
			enabled: !scenarioEffectSize.checked
		}
		CheckBox
		{
			name: "powerSpecified"
			label: qsTr("Power")
            info: qsTr("The chance to reject the null hypothesis if the effect equals the minimal effect size. Uncheck to define the E-variables without planning.")
			checked: true
			childrenOnSameRow: true
			enabled: !scenarioPower.checked
			DoubleField { name: "power"; defaultValue: 0.8; min: 0.01; max: 0.999; decimals: 3 }
		}
		IntegerField
		{
			name: "plannedSampleSize"
			label: design.twoSamples ? qsTr("Planned sample size n₁") : qsTr("Planned sample size n")
			info: qsTr("The sample size to plan for. With optional stopping the study can stop earlier, or continue beyond it.")
			defaultValue: 50; min: 2
			enabled: !scenarioSampleSize.checked
		}
		IntegerField
		{
			name: "plannedSampleSize2"
			label: qsTr("Planned sample size n₂")
			defaultValue: 50; min: 2
			visible: design.twoSamples
			enabled: !scenarioSampleSize.checked
		}
	}

	RadioButtonGroup
	{
		name: "alternative"
		title: qsTr("Alternative hypothesis")
		RadioButton { value: "twoSided"; label: qsTr("Effect ≠ 0"); checked: true; info: qsTr("Two-sided alternative.") }
		RadioButton { value: "greater"; label: qsTr("Effect > 0"); info: qsTr("One-sided alternative: the mean (of the first group) is larger.") }
		RadioButton { value: "less"; label: qsTr("Effect < 0"); info: qsTr("One-sided alternative: the mean (of the first group) is smaller.") }
	}

	Group
	{
		DoubleField
		{
			name: "alpha"
			label: qsTr("Type I error α")
            info: qsTr("The null hypothesis is rejected as soon as the e-value crosses 1/α. This holds at any moment, however often the data are looked at.")
			defaultValue: 0.05; min: 0.0001; max: 0.5; decimals: 4
		}
		CheckBox
		{
			name: "relevanceTest"
			label: qsTr("Relevance test")
			info: qsTr("Also test whether the effect is smaller than the minimal effect size. A small e-relevance value is evidence that the effect is smaller than relevant, which allows for stopping for futility.")
			checked: true
			childrenOnSameRow: true
			DoubleField
			{
				name: "alphaRelevance"
				label: qsTr("α relevance")
                info: qsTr("The effect is declared smaller than relevant as soon as the e-relevance value dips below this value.")
				defaultValue: 0.05; min: 0.0001; max: 0.5; decimals: 4
			}
		}
		CheckBox
		{
			name: "sigmaKnown"
			label: qsTr("Known standard deviation σ")
			info: qsTr("If the population standard deviation is known, the test is a z-test with this σ. Otherwise the standard deviation is estimated, and the test is a t-test.")
			childrenOnSameRow: true
			DoubleField { name: "sigma"; defaultValue: 1; min: 0.0001; decimals: 4 }
		}
	}

	CheckBox
	{
		name: "designPlot"
		label: qsTr("Stopping times under the design")
		info: qsTr("The simulated sample sizes at which the test stops if the effect equals the minimal effect size. Only available for a design with a power or a planned sample size.")
		checked: true
		Layout.columnSpan: 2
	}
}
