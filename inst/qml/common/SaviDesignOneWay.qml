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

// The design of a savi one-way analysis of (co)variance: what is fixed
// before the data are seen. The defaults give a complete design.
//
// Note: safestats designs these tests from the minimal effect size only.
// There is no planned sample size, power or relevance test yet.
Group
{
	title: qsTr("Design")
	columns: 2

	Group
	{
		DoubleField
		{
			name: "minimalEffectSize"
			label: qsTr("Minimal effect size δ")
			info: qsTr("The smallest standardised difference between group means that is of interest.")
			defaultValue: 0.5; min: 0.01; max: 10; decimals: 3
		}
		DoubleField
		{
			name: "alpha"
			label: qsTr("Type I error α")
            info: qsTr("The null hypothesis that all (adjusted) group means are equal is rejected as soon as the e-value crosses least 1/α. This holds at any moment, however often the data are looked at.")
			defaultValue: 0.05; min: 0.0001; max: 0.5; decimals: 4
		}
		CheckBox
		{
			name: "sigmaKnown"
			label: qsTr("Known standard deviation σ")
			info: qsTr("If the residual standard deviation is known, it is used in the test. Otherwise it is estimated.")
			childrenOnSameRow: true
			DoubleField { name: "sigma"; defaultValue: 1; min: 0.0001; decimals: 4 }
		}
	}

	RadioButtonGroup
	{
		name: "minimalEffectSizeRule"
		title: qsTr("The minimal effect size holds for")
		info: qsTr("How the minimal effect size of several groups is turned into the parameter of the test, see the help file of designSaviAnova in safestats.")
		RadioButton { value: "oneGroup"; label: qsTr("One group that differs from the others"); checked: true; info: qsTr("The test is made for one group of which the mean differs by δ from the means of the other groups.") }
		RadioButton { value: "leastFavourable"; label: qsTr("Any two groups (least favourable)"); info: qsTr("The test is made for the least favourable means in which two groups differ by δ.") }
	}

	Group
	{
		title: qsTr("Groups and covariates")
		Layout.columnSpan: 2

		CheckBox
		{
			id: fromVariables
			name: "designFromVariables"
			label: qsTr("As in the assigned variables")
			info: qsTr("The number of groups and of covariates of the design are taken from the assigned variables. Uncheck to fix them beforehand, as in a preregistration: the variables then have to agree with the design.")
			checked: true
		}
		IntegerField
		{
			name: "numberOfGroups"
			label: qsTr("Number of groups")
			info: qsTr("The number of groups of the design. Used as long as no fixed factor is assigned, or if the design is fixed beforehand.")
			defaultValue: 3; min: 2; max: 50
		}
		IntegerField
		{
			name: "numberOfCovariates"
			label: qsTr("Number of covariates")
			info: qsTr("The number of covariates of the design. Without covariates the test is a one-way ANOVA.")
			defaultValue: 0; min: 0; max: 50
		}
	}
}
