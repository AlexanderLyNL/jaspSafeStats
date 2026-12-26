import QtQuick
import JASP.Module

Description
{
	name		: "jaspSafeStats"
	title		: qsTr("Safe Anytime-Valid Inference")
	description	: qsTr("Design and run safe anytime-valid tests with e-values")
	version		: "0.5"
    author		: "Alexander Ly, Sebastian Arias, Sebastian Arnold, Udo Boehm, Stephan Bongers, Michele Meziu, Angel Reyero Lobo, Dante de Roos, Meike Snijder-Steinhilber, Yongqi Wang, Peter Grunwald"
	maintainer	: "Alexander Ly <alexander.ly.nl@gmail.com>"
	website		: "https://github.com/AlexanderLyNL/jaspSafeStats/"
    license		: "GPL (>= 3)"
	icon		: "analysis-classical-ttest.svg"
	preloadData	: true
	requiresData: false
	hasWrappers	: false

	GroupTitle
	{
		title:	qsTr("T-Tests")
		icon:	"analysis-classical-ttest.svg"
	}
	Analysis
	{
		title:	qsTr("Savi Independent Samples T-Test")
		menu:	qsTr("Independent Samples T-Test")
		func:	"saviTTestIndependentSamples"
		qml:	"SaviTTestIndependentSamples.qml"
	}
	Analysis
	{
		title:	qsTr("Savi Paired Samples T-Test")
		menu:	qsTr("Paired Samples T-Test")
		func:	"saviTTestPairedSamples"
		qml:	"SaviTTestPairedSamples.qml"
	}
	Analysis
	{
		title:	qsTr("Savi One Sample T-Test")
		menu:	qsTr("One Sample T-Test")
		func:	"saviTTestOneSample"
		qml:	"SaviTTestOneSample.qml"
	}

	Separator {}

	GroupTitle
	{
		title:	qsTr("ANOVA")
		icon:	"analysis-classical-anova.svg"
	}
	Analysis
	{
		title:	qsTr("Savi ANCOVA")
		menu:	qsTr("ANCOVA")
		func:	"saviAncova"
		qml:	"SaviAncova.qml"
	}

	Separator {}

	GroupTitle
	{
		title:	qsTr("Meta-Analysis")
		icon:	"analysis-savi-meta.svg"
	}
	Analysis
	{
		title:	qsTr("Savi Meta-Analysis")
		menu:	qsTr("Summary Statistics")
		func:	"saviMetaAnalysis"
		qml:	"SaviMetaAnalysis.qml"
	}
	Analysis
	{
		title:	qsTr("Savi IPD Meta-Analysis")
		menu:	qsTr("Individual Participant Data")
		func:	"saviIpdMetaAnalysis"
		qml:	"SaviIpdMetaAnalysis.qml"
	}
}
