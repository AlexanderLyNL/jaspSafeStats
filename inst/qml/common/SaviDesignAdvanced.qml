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

Section
{
	title: qsTr("Advanced Design Options")
	columns: 2

	// For the form: the design options are not used if a design is loaded
	property alias loadsDesign: loadDesign.checked

	// Set by the form: a design without simulated studies has no choice of
	// e-variable, and no simulation settings
	property bool hasSimulations: true

	// Set by the form: whether the type of e-variable can be chosen
	property bool hasEType: hasSimulations

	Group
	{
		title: qsTr("E-variable")
		visible: hasEType

		DropDown
		{
			name: "eType"
			label: qsTr("Type")
			info: qsTr("The e-variable of the test. The moment prior (mom) is the default.")
			values:
			[
				{ label: qsTr("Moment prior (mom)"),			value: "mom" },
				{ label: qsTr("Gaussian prior (eGauss)"),		value: "eGauss" },
				{ label: qsTr("Cauchy prior (eCauchy)"),		value: "eCauchy" },
				{ label: qsTr("Inverse moment prior (imom)"),	value: "imom" },
				{ label: qsTr("GROW"),							value: "grow" }
			]
		}
	}

	Group
	{
		title: qsTr("Simulations")
		visible: hasSimulations

		IntegerField
		{
			name: "numberOfSimulations"
			label: qsTr("Number")
			info: qsTr("The number of simulated studies used to compute the planned sample size, the power or the minimal effect size.")
			defaultValue: 1000; min: 100; max: 100000
		}
		SetSeed { }
	}

	RadioButtonGroup
	{
		name: "designSource"
		title: qsTr("Preregistered design")
		Layout.columnSpan: 2
		info: qsTr("A design can be saved to a file as the preregistration of the test, and loaded again when the data are in.")

		RadioButton
		{
			value: "specify"; label: qsTr("Use the design of this form"); checked: true
		}
		RadioButton
		{
			id: loadDesign
			value: "file"; label: qsTr("Load a saved design")
			info: qsTr("The design options of this form are then not used.")
			childrenOnSameRow: true
			FileSelector
			{
				name: "designFile"
				label: ""
				placeholderText: qsTr("e.g., design.rds")
				filter: "*.rds"
				save: false
				fieldWidth: 220 * preferencesModel.uiScale
			}
		}
	}

	FileSelector
	{
		name: "designSavePath"
		label: qsTr("Save design as")
		info: qsTr("Saves the design to a file, to preregister it and to load it later.")
		placeholderText: qsTr("e.g., design.rds")
		filter: "*.rds"
		save: true
		fieldWidth: 220 * preferencesModel.uiScale
		Layout.columnSpan: 2
	}
}
