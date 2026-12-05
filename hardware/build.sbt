ThisBuild / organization := "flowsz"
ThisBuild / version := "0.1.0"
ThisBuild / scalaVersion := "2.13.10"

lazy val chiselVersion = "3.5.6"
lazy val root = (project in file(".")).settings(
  name := "FlowSZ",
  libraryDependencies ++= Seq(
    "edu.berkeley.cs" %% "chisel3" % chiselVersion,
    "edu.berkeley.cs" %% "chiseltest" % "0.5.6" % Test,
    "org.scalatest" %% "scalatest" % "3.2.15" % Test
  ),
  addCompilerPlugin("edu.berkeley.cs" % "chisel3-plugin" % chiselVersion cross CrossVersion.full),
  Test / parallelExecution := false,
  scalacOptions ++= Seq("-deprecation", "-feature", "-unchecked", "-Xcheckinit", "-language:reflectiveCalls")
)
