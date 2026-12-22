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

// The design of a savi meta-analysis: the test of one study or site, and
// the thresholds of the meta-analysis. The defaults give a complete design.
//
// Note: The design of a study only defines its e-variable. A meta-analysis
// has no planned sample size.
Group
{
	title: qsTr("Design")
	columns: 2

	// Set by the form
	property string effectSizeLabel: qsTr("Minimal effect size δ")
	property string effectSizeInfo: qsTr("The smallest standardised effect size that is of interest.")
	property double effectSizeMax: 10
    property double alphaMetaDefault: 0.000125
	property bool hasAlternative: true

	Group
	{
		title: qsTr("Study")

		DoubleField
		{
			name: "minimalEffectSize"
			label: effectSizeLabel
			info: effectSizeInfo
			defaultValue: 0.5; min: 0.001; max: effectSizeMax; decimals: 3
		}
		DropDown
		{
			name: "alternative"
			label: qsTr("Alternative")
			visible: hasAlternative
			info: qsTr("The direction of the effect under the alternative hypothesis.")
			values:
			[
				{ label: qsTr("Two-sided"),	value: "twoSided" },
				{ label: qsTr("Greater"),	value: "greater" },
				{ label: qsTr("Less"),		value: "less" }
			]
		}
		DoubleField
		{
			name: "alpha"
			label: qsTr("Type I error α of a study")
			info: qsTr("The threshold 1/α of the e-value of a single study or site. It is shown for information: the decision is that of the meta-analysis.")
			defaultValue: 0.05; min: 0.0001; max: 0.5; decimals: 4
		}
		CheckBox
		{
			name: "relevanceTest"
			label: qsTr("Relevance test, with α")
            info: qsTr("Also tests whether the effect is smaller than the minimal effect size. Not yet available for the analysis of (co)variance.")
			checked: true
			childrenOnSameRow: true
			DoubleField { name: "alphaRelevance"; defaultValue: 0.05; min: 0.0001; max: 0.5; decimals: 4 }
		}
	}

	Group
	{
		title: qsTr("Meta-analysis")

		DoubleField
		{
			name: "alphaMeta"
			label: qsTr("Type I error α")
            info: qsTr("The global null hypothesis is rejected as soon as the meta e-value is at least 1/α. This holds at any moment, however often studies or participants are added.")
			defaultValue: alphaMetaDefault; min: 0.000001; max: 0.5; decimals: 6
		}
		DoubleField
		{
			name: "alphaRelevanceMeta"
			label: qsTr("Relevance α")
            info: qsTr("The effect is declared smaller than relevant as soon as the meta e-relevance dips below this value.")
			defaultValue: alphaMetaDefault; min: 0.000001; max: 0.5; decimals: 6
		}
	}
}
