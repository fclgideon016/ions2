extends Node

var visited: Array[String] = []
var credits: int = 0
var shops: Array[String] = []

func reset() -> void:
	visited.clear()
	credits = 0
	shops.clear()
