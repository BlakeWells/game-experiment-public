class_name Hunger
extends RefCounted
## How hungry somebody is who lives on bodies, from 0 to 1. A mimic has one; anybody else who gets as far as that can
## have one too. It knows nothing about who it belongs to.

## Hours from having eaten enough until there is nothing left.
const LASTS := 30.0
const FED := 0.4
const HUNGRY := 0.6
## This empty it starts to look around for something.
const LOOKS := 0.3
## A body is so many meals, and one of those is enough. It has two meals a day, so that is one body a day.
const MEALS_IN_BODY := 2.0
## What it does to the mood: angrier and bolder, all of it once there is nothing left at all.
const PULLS := Vector2(0.7, 0.5)

## The rhythm over the 30 days of a game on this map. With no body left that it can get at, somebody hungry hunts for this many hours. Then they go
## down where nobody follows, for so many hours, and come back with a new body.
const HUNTS := Vector2(24.0, 48.0)
const GONE := Vector2(6.0, 12.0)

## Wounds use it up: badly hurt it empties so many times as fast, and healing from nothing to whole costs so much of a meal. That
## alone never makes anybody starve.
const HURT_EMPTIES := 2.0
const HEALING_COSTS := 0.35
const HEALING_LEAVES := 0.85

var level := 0.28


## `hurt` is the share of its health that is gone.
func pass_time(hours: float, hurt := 0.0) -> void:
	level = minf(1.0, level + hours / LASTS * lerpf(1.0, HURT_EMPTIES, clampf(hurt, 0.0, 1.0)))


## It has healed so much of its health.
func heals(share: float) -> void:
	level = maxf(level, minf(HEALING_LEAVES, level + share * HEALING_COSTS))


## A part of one meal, off a body. Returns whether there is more of it.
func eat(from: Corpse, part: float) -> bool:
	from.tear()
	part = minf(part, from.left * MEALS_IN_BODY)
	level = maxf(0.0, level - part)
	from.left = maxf(0.0, from.left - part / MEALS_IN_BODY)
	if from.left < 0.01:
		from.left = 0.0
	return from.left > 0.0


func is_fed() -> bool:
	return level < FED


func is_hungry() -> bool:
	return level >= HUNGRY


func pull() -> Vector2:
	return PULLS * clampf((level - HUNGRY) / (1.0 - HUNGRY) * 0.6 + 0.4, 0.0, 1.0) if is_hungry() else Vector2.ZERO


## How fast it walks about, and how often it is heard, compared with usual.
func pace() -> float:
	return 0.8 if is_fed() else (1.4 if is_hungry() else 1.0)


func words() -> String:
	return "fed" if is_fed() else ("hungry" if is_hungry() else "peckish")
