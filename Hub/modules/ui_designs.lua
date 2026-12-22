local Mod = {}

local M = { alive = false, cards = {}, trial = 0, run = 0 }

Mod.LIST = {
	{ id = "original", name = "Original", desc = "Side panels and a dock" },
	{ id = "tiles", name = "Tiles", desc = "Windows snap into a grid" },
	{ id = "drawers", name = "Drawers", desc = "Panels slide from the edge" },
	{ id = "island", name = "Island", desc = "The island is the menu" },
	{ id = "pocket", name = "Pocket", desc = "One small window" },
	{ id = "strip", name = "Strip", desc = "A slim bar with a flyout" },
	{ id = "radial", name = "Radial", desc = "A ring of icons" },
	{ id = "shade", name = "Shade", desc = "Pulls down from the top" },
	{ id = "deck", name = "Deck", desc = "Pages are a stack of cards" },
	{ id = "pause", name = "Pause", desc = "Big words, like a game menu" },
	{ id = "carousel", name = "Carousel", desc = "A row of tiles, like a console" },
	{ id = "studio", name = "Studio", desc = "Centered window with a double rail" },
	{ id = "wing", name = "Wing", desc = "Keep everything on the right" },
	{ id = "skyline", name = "Skyline", desc = "Large icons above split panels" },
}

Mod.SPEEDS = { { "off", "Off" }, { "normal", "Normal" }, { "fast", "Fast" } }
Mod.FAST = 1.4
Mod.TRY = 10
Mod.LOOP = 3.2
Mod.GROW = 0.5
Mod.CARD_H = 140
Mod.PREVIEW_H = 84
Mod.STAGE_H = 132
Mod.BOX_W = 200
Mod.BOX_H = 100
Mod.CENTER = { 100, 50 }
Mod.SKY = { { 110, 147, 184 }, { 169, 193, 216 } }
Mod.COLORS = {
	k = { 10, 10, 12, 0 },
	p = { 22, 22, 25, 0 },
	c = { 40, 40, 45, 0 },
	l = { 70, 70, 76, 0 },
	g = { 120, 120, 128, 0 },
	w = { 255, 255, 255, 0 },
	v = { 0, 0, 0, 0.3 },
	d = { 0, 0, 0, 0.5 },
	o = { 255, 255, 255, 1 },
}
Mod.BOUNCY = { pop = true, fly = true }

Mod.RAW = {
	studio = {
		{ 20, 10, 160, 80, 6, "p", "pop" },
		{ 25, 26, 9, 9, 3, "w", "pop" },
		{ 36, 26, 9, 9, 3, "c", "pop" },
		{ 25, 38, 9, 9, 3, "c", "pop" },
		{ 36, 38, 9, 9, 3, "c", "pop" },
		{ 25, 50, 9, 9, 3, "c", "pop" },
		{ 36, 50, 9, 9, 3, "c", "pop" },
		{ 25, 62, 9, 9, 3, "c", "pop" },
		{ 36, 62, 9, 9, 3, "c", "pop" },
		{ 25, 74, 9, 9, 3, "c", "pop" },
		{ 36, 74, 9, 9, 3, "c", "pop" },
		{ 50, 22, 63, 63, 5, "k", "pop" },
		{ 55, 27, 22, 4, 2, "w", "pop" },
		{ 55, 36, 53, 8, 3, "l", "pop" },
		{ 55, 47, 53, 8, 3, "c", "pop" },
		{ 55, 58, 53, 8, 3, "c", "pop" },
		{ 55, 69, 53, 8, 3, "c", "pop" },
		{ 118, 22, 56, 35, 4, "c", "pop" },
		{ 123, 27, 15, 15, 8, "g", "fade" },
		{ 123, 46, 46, 6, 2, "w", "fade" },
		{ 50, 15, 29, 4, 2, "w", "fade" },
	},
	wing = {
		{ 103, 21, 73, 63, 5, "k", "right" },
		{ 108, 26, 22, 4, 2, "w", "right" },
		{ 108, 35, 63, 8, 3, "l", "right" },
		{ 108, 46, 63, 8, 3, "c", "right" },
		{ 108, 57, 63, 8, 3, "c", "right" },
		{ 108, 68, 63, 8, 3, "c", "right" },
		{ 181, 10, 15, 80, 7, "k", "right" },
		{ 184, 15, 9, 9, 4, "c", "right" },
		{ 184, 25, 9, 9, 4, "w", "right" },
		{ 184, 35, 9, 9, 4, "c", "right" },
		{ 184, 45, 9, 9, 4, "c", "right" },
		{ 184, 55, 9, 9, 4, "c", "right" },
		{ 184, 65, 9, 9, 4, "c", "right" },
		{ 184, 75, 9, 9, 4, "c", "right" },
		{ 103, 12, 32, 5, 2, "w", "right" },
		{ 156, 11, 20, 7, 3, "k", "right" },
	},
	skyline = {
		{ 32, 3, 136, 18, 8, "k", "drop" },
		{ 36, 6, 12, 12, 4, "w", "pop" },
		{ 50, 6, 12, 12, 4, "c", "pop" },
		{ 64, 6, 12, 12, 4, "c", "pop" },
		{ 78, 6, 12, 12, 4, "c", "pop" },
		{ 92, 6, 12, 12, 4, "c", "pop" },
		{ 106, 6, 12, 12, 4, "c", "pop" },
		{ 120, 6, 12, 12, 4, "c", "pop" },
		{ 134, 6, 12, 12, 4, "c", "pop" },
		{ 148, 6, 12, 12, 4, "c", "pop" },
		{ 5, 29, 63, 64, 5, "k", "rise" },
		{ 10, 34, 22, 4, 2, "w", "rise" },
		{ 10, 43, 53, 8, 3, "l", "rise" },
		{ 10, 54, 53, 8, 3, "c", "rise" },
		{ 10, 65, 53, 8, 3, "c", "rise" },
		{ 10, 76, 53, 8, 3, "c", "rise" },
		{ 132, 29, 63, 64, 5, "k", "rise" },
		{ 137, 34, 53, 26, 4, "c", "rise" },
		{ 142, 39, 15, 15, 8, "g", "fade" },
		{ 161, 42, 22, 4, 2, "w", "fade" },
		{ 137, 65, 53, 9, 3, "c", "rise" },
		{ 137, 77, 53, 9, 3, "c", "rise" },
	},
	original = {
		{ 82, 3, 36, 6, 3, "k" }, { 8, 6, 34, 5, 2, "w", "left" }, { 8, 13, 22, 3, 1, "g", "left" }, { 160, 5, 26, 8, 4, "k", "right" },
		{ 188, 5, 8, 8, 4, "k", "right" }, { 6, 20, 62, 66, 6, "k", "left" }, { 10, 25, 54, 9, 3, "l", "left" }, { 10, 37, 54, 9, 3, "c", "left" },
		{ 10, 49, 54, 9, 3, "c", "left" }, { 10, 61, 54, 9, 3, "c", "left" }, { 10, 73, 54, 9, 3, "c", "left" }, { 140, 20, 54, 66, 6, "k", "right" },
		{ 144, 24, 46, 22, 4, "c", "right" }, { 144, 50, 46, 8, 3, "c", "right" }, { 144, 61, 46, 8, 3, "c", "right" },
		{ 144, 72, 46, 8, 3, "c", "right" }, { 64, 88, 72, 10, 5, "k", "rise" }, { 66, 89, 20, 8, 4, "c", "rise" }, { 92, 91, 4, 4, 2, "g", "rise" },
		{ 101, 91, 4, 4, 2, "g", "rise" }, { 110, 91, 4, 4, 2, "g", "rise" }, { 119, 91, 4, 4, 2, "g", "rise" }, { 128, 91, 4, 4, 2, "g", "rise" },
	},
	tiles = {
		{ 0, 0, 200, 7, 0, "k" }, { 4, 2, 10, 3, 1, "g" }, { 16, 2, 12, 3, 1, "w" }, { 30, 2, 10, 3, 1, "g" }, { 42, 2, 10, 3, 1, "g" },
		{ 172, 2, 24, 3, 1, "g" }, { 3, 10, 50, 87, 4, "k" }, { 7, 15, 42, 6, 2, "l" }, { 7, 24, 42, 6, 2, "c" }, { 7, 33, 42, 6, 2, "c" },
		{ 7, 42, 42, 6, 2, "c" }, { 7, 51, 42, 6, 2, "c" }, { 7, 60, 42, 6, 2, "c" }, { 7, 69, 42, 6, 2, "c" }, { 57, 10, 88, 58, 4, "o" },
		{ 57, 72, 88, 25, 4, "k" }, { 61, 76, 17, 17, 3, "c" }, { 82, 81, 2, 6, 1, "w" }, { 87, 79, 2, 10, 1, "w" }, { 92, 81, 2, 7, 1, "w" },
		{ 97, 78, 2, 12, 1, "w" }, { 102, 80, 2, 8, 1, "l" }, { 107, 82, 2, 5, 1, "l" }, { 112, 80, 2, 9, 1, "l" }, { 117, 79, 2, 11, 1, "l" },
		{ 122, 81, 2, 6, 1, "l" }, { 127, 80, 2, 8, 1, "l" }, { 132, 79, 2, 10, 1, "l" }, { 137, 81, 2, 7, 1, "l" }, { 149, 10, 48, 46, 4, "k" },
		{ 153, 15, 10, 10, 3, "g" }, { 166, 16, 22, 4, 1, "w" }, { 166, 22, 14, 3, 1, "g" }, { 153, 30, 40, 6, 2, "w" }, { 153, 39, 40, 6, 2, "c" },
		{ 153, 48, 19, 5, 2, "c" }, { 174, 48, 19, 5, 2, "c" }, { 149, 60, 48, 37, 4, "k", "pop" }, { 149, 60, 48, 4, 2, "w", "pop" },
		{ 153, 68, 40, 5, 2, "c", "pop" }, { 153, 77, 40, 5, 2, "c", "pop" }, { 153, 86, 40, 5, 2, "c", "pop" },
	},
	drawers = {
		{ 0, 0, 13, 100, 0, "k" }, { 3, 4, 7, 7, 4, "w" }, { 5, 16, 3, 3, 2, "l" }, { 5, 24, 3, 3, 2, "l" }, { 5, 32, 3, 3, 2, "l" },
		{ 5, 40, 3, 3, 2, "l" }, { 5, 48, 3, 3, 2, "l" }, { 5, 64, 3, 3, 2, "l" }, { 5, 72, 3, 3, 2, "l" }, { 5, 80, 3, 3, 2, "l" },
		{ 3, 54, 7, 7, 3, "w" }, { 13, 0, 62, 100, 0, "k" }, { 19, 8, 28, 6, 2, "w" }, { 19, 16, 20, 3, 1, "g" }, { 19, 23, 50, 7, 3, "c" },
		{ 19, 33, 50, 6, 3, "c" }, { 19, 43, 50, 8, 3, "l" }, { 19, 53, 50, 8, 3, "c" }, { 19, 63, 50, 8, 3, "c" }, { 19, 73, 50, 8, 3, "c" },
		{ 19, 83, 50, 8, 3, "c" }, { 75, 0, 52, 100, 0, "p", "under" }, { 81, 10, 16, 16, 8, "g", "under" }, { 81, 30, 30, 5, 2, "w", "under" },
		{ 81, 38, 22, 3, 1, "g", "under" }, { 81, 46, 40, 8, 4, "w", "under" }, { 81, 58, 12, 10, 3, "c", "under" }, { 95, 58, 12, 10, 3, "c", "under" },
		{ 109, 58, 12, 10, 3, "c", "under" }, { 81, 74, 40, 5, 2, "c", "under" }, { 81, 84, 40, 5, 2, "c", "under" }, { 193, 14, 7, 16, 2, "k" },
		{ 193, 60, 7, 14, 2, "k" }, { 151, 28, 49, 46, 5, "p", "right" }, { 156, 34, 34, 5, 2, "c", "right" }, { 156, 42, 34, 5, 2, "c", "right" },
		{ 156, 50, 34, 5, 2, "c", "right" }, { 156, 62, 34, 7, 3, "w", "right" },
	},
	island = {
		{ 55, 3, 90, 10, 5, "k", "widen" }, { 60, 6, 10, 4, 2, "w", "fade" }, { 76, 6, 3, 3, 2, "l", "fade" }, { 84, 6, 3, 3, 2, "l", "fade" },
		{ 92, 6, 3, 3, 2, "l", "fade" }, { 100, 6, 3, 3, 2, "l", "fade" }, { 108, 6, 3, 3, 2, "l", "fade" }, { 116, 6, 3, 3, 2, "w", "fade" },
		{ 124, 6, 3, 3, 2, "l", "fade" }, { 88, 12, 24, 8, 0, "k", "fade" }, { 36, 18, 128, 62, 8, "k", "drop" }, { 42, 25, 44, 6, 2, "l", "fade", 0.12 },
		{ 42, 34, 44, 6, 2, "c", "fade", 0.12 }, { 42, 43, 44, 6, 2, "c", "fade", 0.12 }, { 42, 52, 44, 6, 2, "c", "fade", 0.12 },
		{ 42, 61, 44, 6, 2, "c", "fade", 0.12 }, { 42, 70, 44, 6, 2, "c", "fade", 0.12 }, { 92, 25, 66, 48, 5, "p", "fade", 0.12 },
		{ 97, 30, 12, 12, 6, "g", "fade", 0.12 }, { 113, 32, 26, 4, 1, "w", "fade", 0.12 }, { 113, 38, 18, 3, 1, "g", "fade", 0.12 },
		{ 97, 48, 56, 7, 3, "w", "fade", 0.12 }, { 97, 59, 16, 8, 3, "c", "fade", 0.12 }, { 116, 59, 16, 8, 3, "c", "fade", 0.12 },
		{ 135, 59, 16, 8, 3, "c", "fade", 0.12 }, { 185, 56, 11, 11, 6, "g", "pop" }, { 185, 70, 11, 11, 6, "k", "pop", 0.05 },
		{ 185, 84, 11, 11, 6, "k", "pop", 0.1 },
	},
	pocket = {
		{ 8, 10, 70, 84, 8, "k", "rise" }, { 14, 15, 26, 5, 2, "w", "rise" }, { 64, 15, 5, 5, 3, "c", "rise" }, { 71, 15, 5, 5, 3, "c", "rise" },
		{ 14, 24, 58, 5, 2, "c", "rise" }, { 14, 33, 58, 7, 3, "l", "rise" }, { 14, 42, 58, 7, 3, "c", "rise" }, { 14, 51, 58, 7, 3, "c", "rise" },
		{ 14, 60, 58, 7, 3, "c", "rise" }, { 14, 69, 58, 7, 3, "c", "rise" }, { 12, 81, 62, 10, 5, "p", "rise" }, { 14, 82, 24, 8, 4, "w", "rise" },
		{ 40, 82, 8, 8, 4, "c", "rise" }, { 50, 82, 8, 8, 4, "c", "rise" }, { 92, 70, 64, 16, 8, "k", "pop", 0.15 },
		{ 94, 72, 12, 12, 6, "g", "pop", 0.15 }, { 110, 75, 30, 3, 1, "w", "pop", 0.15 }, { 110, 80, 22, 2, 1, "l", "pop", 0.15 },
		{ 144, 72, 10, 12, 5, "w", "pop", 0.15 },
	},
	strip = {
		{ 5, 12, 12, 76, 6, "k" }, { 7, 15, 8, 8, 4, "w" }, { 9, 27, 4, 4, 2, "l" }, { 9, 34, 4, 4, 2, "l" }, { 9, 41, 4, 4, 2, "l" },
		{ 9, 48, 4, 4, 2, "l" }, { 9, 62, 4, 4, 2, "l" }, { 9, 69, 4, 4, 2, "l" }, { 9, 76, 4, 4, 2, "l" }, { 7, 54, 8, 8, 4, "w" },
		{ 20, 12, 74, 66, 8, "k", "unfold" }, { 26, 18, 30, 5, 2, "w", "fade", 0.12 }, { 26, 26, 62, 6, 3, "c", "fade", 0.12 },
		{ 66, 26, 22, 6, 3, "l", "fade", 0.12 }, { 26, 36, 62, 7, 3, "c", "fade", 0.12 }, { 83, 37, 4, 4, 2, "g", "fade", 0.12 },
		{ 26, 45, 62, 7, 3, "l", "fade", 0.15 }, { 83, 46, 4, 4, 2, "w", "fade", 0.15 }, { 26, 54, 62, 7, 3, "c", "fade", 0.18 },
		{ 83, 55, 4, 4, 2, "g", "fade", 0.18 }, { 26, 63, 62, 7, 3, "c", "fade", 0.21 }, { 83, 64, 4, 4, 2, "g", "fade", 0.21 },
		{ 20, 82, 58, 14, 7, "k", "pop", 0.2 }, { 22, 84, 10, 10, 5, "g", "pop", 0.2 }, { 36, 88, 30, 2, 1, "w", "pop", 0.2 },
	},
	radial = {
		{ 58, 8, 84, 84, 42, "d", "fade" }, { 92, 42, 16, 16, 8, "k" }, { 97, 47, 6, 6, 3, "w" }, { 95, 13, 10, 10, 5, "k", "fly" },
		{ 118, 22, 10, 10, 5, "k", "fly", 0.03 }, { 127, 45, 10, 10, 5, "w", "fly", 0.06 }, { 118, 68, 10, 10, 5, "k", "fly", 0.09 },
		{ 95, 77, 10, 10, 5, "k", "fly", 0.12 }, { 72, 68, 10, 10, 5, "k", "fly", 0.15 }, { 63, 45, 10, 10, 5, "k", "fly", 0.18 },
		{ 72, 22, 10, 10, 5, "k", "fly", 0.21 }, { 150, 22, 46, 56, 6, "k", "fade", 0.2 }, { 154, 26, 14, 14, 4, "g", "fade", 0.2 },
		{ 154, 44, 34, 4, 2, "w", "fade", 0.2 }, { 154, 51, 24, 3, 1, "g", "fade", 0.2 }, { 166, 58, 12, 12, 6, "w", "fade", 0.2 },
		{ 154, 73, 38, 2, 1, "l", "fade", 0.2 },
	},
	shade = {
		{ 4, 0, 192, 54, 8, "k", "drop" }, { 10, 5, 16, 6, 2, "w", "fade", 0.12 }, { 70, 5, 60, 7, 3, "c", "fade", 0.12 },
		{ 82, 5, 14, 7, 3, "w", "fade", 0.12 }, { 184, 5, 7, 7, 3, "c", "fade", 0.12 }, { 10, 17, 52, 6, 2, "l", "fade", 0.15 },
		{ 10, 25, 52, 6, 2, "c", "fade", 0.15 }, { 10, 33, 52, 6, 2, "c", "fade", 0.15 }, { 10, 41, 52, 6, 2, "c", "fade", 0.15 },
		{ 68, 17, 56, 30, 4, "p", "fade", 0.18 }, { 72, 21, 10, 10, 5, "g", "fade", 0.18 }, { 85, 23, 24, 4, 1, "w", "fade", 0.18 },
		{ 72, 37, 48, 6, 3, "w", "fade", 0.18 }, { 130, 17, 30, 14, 3, "p", "fade", 0.21 }, { 163, 17, 30, 14, 3, "w", "fade", 0.21 },
		{ 130, 34, 30, 13, 3, "p", "fade", 0.21 }, { 163, 34, 30, 13, 3, "p", "fade", 0.21 }, { 92, 49, 16, 2, 1, "l", "fade", 0.21 },
	},
	deck = {
		{ 70, 12, 64, 70, 8, "c" }, { 66, 17, 72, 72, 8, "p" }, { 62, 22, 80, 74, 8, "k" }, { 68, 28, 30, 6, 2, "w" }, { 68, 38, 68, 7, 3, "l" },
		{ 68, 47, 68, 7, 3, "c" }, { 68, 56, 68, 7, 3, "c" }, { 68, 65, 68, 7, 3, "c" }, { 68, 74, 68, 7, 3, "c" }, { 68, 83, 68, 7, 3, "c" },
		{ 62, 22, 80, 74, 8, "k", "deal" }, { 68, 28, 16, 16, 8, "g", "deal" }, { 68, 48, 34, 6, 2, "w", "deal" }, { 68, 57, 24, 3, 1, "g", "deal" },
		{ 68, 64, 68, 9, 4, "w", "deal" }, { 68, 77, 20, 12, 4, "c", "deal" }, { 92, 77, 20, 12, 4, "c", "deal" }, { 116, 77, 20, 12, 4, "c", "deal" },
		{ 156, 72, 15, 20, 4, "k", false, 0, -10 }, { 169, 70, 15, 20, 4, "k" }, { 182, 72, 15, 20, 4, "k", false, 0, 10 },
	},
	pause = {
		{ 0, 0, 200, 100, 0, "v", "fade" }, { 10, 9, 22, 2, 1, "g", "fade" }, { 10, 16, 26, 5, 2, "l", "left" }, { 10, 25, 34, 5, 2, "l", "left", 0.03 },
		{ 10, 34, 30, 5, 2, "l", "left", 0.06 }, { 10, 43, 24, 5, 2, "w", "left", 0.09 }, { 10, 52, 36, 5, 2, "l", "left", 0.12 },
		{ 10, 61, 28, 5, 2, "l", "left", 0.15 }, { 10, 70, 30, 5, 2, "l", "left", 0.18 }, { 10, 79, 22, 5, 2, "l", "left", 0.21 },
		{ 5, 43, 2, 5, 1, "w", "left", 0.09 }, { 76, 14, 46, 9, 2, "w", "fade", 0.15 }, { 76, 26, 26, 3, 1, "g", "fade", 0.15 },
		{ 76, 36, 44, 4, 1, "w", "fade", 0.15 }, { 76, 45, 44, 4, 1, "l", "fade", 0.15 }, { 76, 54, 44, 4, 1, "l", "fade", 0.15 },
		{ 76, 63, 44, 4, 1, "l", "fade", 0.15 }, { 76, 72, 44, 4, 1, "l", "fade", 0.15 }, { 76, 81, 44, 4, 1, "l", "fade", 0.15 },
		{ 134, 36, 40, 7, 2, "w", "fade", 0.18 }, { 134, 46, 26, 3, 1, "g", "fade", 0.18 }, { 134, 56, 8, 6, 2, "c", "fade", 0.18 },
		{ 145, 57, 26, 4, 1, "w", "fade", 0.18 }, { 134, 65, 8, 6, 2, "c", "fade", 0.18 }, { 145, 66, 26, 4, 1, "g", "fade", 0.18 },
		{ 134, 74, 8, 6, 2, "c", "fade", 0.18 }, { 145, 75, 26, 4, 1, "g", "fade", 0.18 }, { 134, 83, 8, 6, 2, "c", "fade", 0.18 },
		{ 145, 84, 26, 4, 1, "g", "fade", 0.18 }, { 10, 90, 16, 4, 1, "c", "fade" }, { 30, 90, 16, 4, 1, "c", "fade" }, { 50, 90, 16, 4, 1, "c", "fade" },
	},
	carousel = {
		{ 0, 60, 200, 40, 0, "d" }, { 36, 6, 128, 58, 8, "k", "rise", 0.1 }, { 42, 11, 30, 6, 2, "w", "rise", 0.1 },
		{ 42, 21, 46, 6, 2, "l", "rise", 0.1 }, { 42, 29, 46, 6, 2, "c", "rise", 0.1 }, { 42, 37, 46, 6, 2, "c", "rise", 0.1 },
		{ 42, 45, 46, 6, 2, "c", "rise", 0.1 }, { 42, 53, 46, 6, 2, "c", "rise", 0.1 }, { 94, 21, 64, 38, 5, "p", "rise", 0.1 },
		{ 99, 26, 12, 12, 6, "g", "rise", 0.1 }, { 114, 28, 26, 4, 1, "w", "rise", 0.1 }, { 99, 44, 54, 7, 3, "w", "rise", 0.1 },
		{ 8, 74, 16, 16, 5, "k", "rise" }, { 28, 74, 16, 16, 5, "k", "rise" }, { 48, 74, 16, 16, 5, "k", "rise" }, { 68, 74, 16, 16, 5, "k", "rise" },
		{ 116, 74, 16, 16, 5, "k", "rise" }, { 136, 74, 16, 16, 5, "k", "rise" }, { 156, 74, 16, 16, 5, "k", "rise" }, { 176, 74, 16, 16, 5, "k", "rise" },
		{ 89, 70, 22, 22, 6, "w", "pop", 0.1 }, { 92, 94, 16, 3, 1, "w", "fade", 0.1 },
	},
}

function Mod.find(id)
	for _, d in ipairs(Mod.LIST) do
		if d.id == id then return d end
	end
	return nil
end

function Mod.nameOf(id)
	local d = Mod.find(id)
	return d and d.name or "Original"
end

function Mod.isReady(shapes, id)
	return type(shapes) == "table" and shapes[id] ~= nil
end

function Mod.speedOf(S)
	if S.animations == false then return "off" end
	if (tonumber(S.animSpeed) or 1) >= 1.3 then return "fast" end
	return "normal"
end

function Mod.setSpeed(S, v)
	if v == "off" then
		S.animations = false
	elseif v == "fast" then
		S.animations = true
		S.animSpeed = Mod.FAST
	else
		S.animations = true
		S.animSpeed = 1
	end
end

function Mod.preview(id)
	local out = {}
	for _, r in ipairs(Mod.RAW[id] or {}) do
		local c = Mod.COLORS[r[6]] or Mod.COLORS.k
		out[#out + 1] = {
			x = r[1] / Mod.BOX_W,
			y = r[2] / Mod.BOX_H,
			w = r[3] / Mod.BOX_W,
			h = r[4] / Mod.BOX_H,
			r = r[5],
			c = r[6],
			kind = r[7] or nil,
			delay = r[8] or 0,
			rot = r[9] or 0,
			alpha = c[4] or 0,
			outline = r[6] == "o",
		}
	end
	return out
end

function Mod.from(p)
	local k = p.kind
	if k == "left" then return { x = p.x - 0.35, y = p.y, w = p.w, h = p.h } end
	if k == "right" then return { x = p.x + 0.35, y = p.y, w = p.w, h = p.h } end
	if k == "under" then return { x = p.x - 0.22, y = p.y, w = p.w, h = p.h } end
	if k == "rise" then return { x = p.x, y = p.y + 0.12, w = p.w, h = p.h, fade = true } end
	if k == "pop" then return { x = p.x + p.w * 0.2, y = p.y + p.h * 0.2, w = p.w * 0.6, h = p.h * 0.6, fade = true } end
	if k == "widen" then return { x = p.x + p.w * 0.3, y = p.y, w = p.w * 0.4, h = p.h } end
	if k == "drop" then return { x = p.x, y = p.y, w = p.w, h = 0 } end
	if k == "unfold" then return { x = p.x, y = p.y, w = 0, h = p.h } end
	if k == "fade" then return { x = p.x, y = p.y, w = p.w, h = p.h, fade = true } end
	if k == "deal" then return { x = p.x + 0.3, y = p.y, w = p.w, h = p.h, fade = true, rot = 8 } end
	if k == "fly" then
		return { x = Mod.CENTER[1] / Mod.BOX_W - p.w / 2, y = Mod.CENTER[2] / Mod.BOX_H - p.h / 2, w = p.w, h = p.h, fade = true }
	end
	return nil
end

function Mod.current()
	local Core, S = M.ctx.Core, M.ctx.S
	return Core.designTrial or S.uiDesign or "original"
end

function Mod.ready(id)
	return Mod.isReady(M.ctx.Core.DESIGN_SHAPES, id)
end

local function tell(text, kind, dur)
	if M.ctx.notify then M.ctx.notify("UI Designs", text, kind or "info", dur or 2.5) end
end

local function color(key)
	local c = Mod.COLORS[key] or Mod.COLORS.k
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function sky(box)
	local top, low = Mod.SKY[1], Mod.SKY[2]
	box.BackgroundColor3 = Color3.fromRGB(low[1], low[2], low[3])
	pcall(function()
		M.ctx.UI.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromRGB(top[1], top[2], top[3]), Color3.fromRGB(low[1], low[2], low[3])),
		}, box)
	end)
end

function Mod.scene(box, id)
	local UI = M.ctx.UI
	local parts = {}
	for i, p in ipairs(Mod.preview(id)) do
		local f = UI.new("Frame", {
			Name = "Part" .. i,
			BackgroundColor3 = color(p.c),
			BackgroundTransparency = p.outline and 1 or p.alpha,
			BorderSizePixel = 0,
			Position = UDim2.fromScale(p.x, p.y),
			Size = UDim2.fromScale(p.w, p.h),
			Rotation = p.rot,
			ZIndex = 2,
		}, box)
		if p.r > 0 then UI.corner(f, p.r) end
		if p.outline then UI.stroke(f, color("w"), 1, 0.45) end
		parts[#parts + 1] = { f = f, p = p }
	end
	return parts
end

function Mod.card(parent, d, order)
	local ctx = M.ctx
	local UI, T = ctx.UI, ctx.T
	local font = (ctx.Core and ctx.Core.FONT_B) or ctx.FONT_B
	local b = UI.button(parent, { Name = "Design_" .. d.id, BackgroundColor3 = T.card, LayoutOrder = order, Text = "", AutoButtonColor = false })
	UI.corner(b, 14)
	local stroke = UI.stroke(b, T.stroke, 1.5, 1)
	local box = UI.new("Frame", { Name = "Preview", BorderSizePixel = 0, ClipsDescendants = true, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, Mod.PREVIEW_H) }, b)
	UI.corner(box, 10)
	sky(box)
	local parts = Mod.scene(box, d.id)
	local top = 8 + Mod.PREVIEW_H + 8
	local name = UI.label(b, { Name = "Title", Text = d.name, Font = font, TextSize = 12, Position = UDim2.fromOffset(10, top), Size = UDim2.new(1, -20, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd })
	local desc = UI.label(b, { Name = "Desc", Text = d.desc, TextSize = 10, TextColor3 = T.sub, Position = UDim2.fromOffset(10, top + 17), Size = UDim2.new(1, -20, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd })
	local chip = UI.label(b, { Name = "Soon", Text = "SOON", Font = font, TextSize = 9, TextColor3 = T.sub, BackgroundColor3 = T.card2 or T.card, BackgroundTransparency = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(40, 16), TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 3 })
	UI.corner(chip, 6)
	local check = UI.new("Frame", { Name = "InUse", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(20, 20), Visible = false, ZIndex = 3, BackgroundColor3 = T.text }, b)
	UI.corner(check, 10)
	if UI.accent then UI.accent(check, "BackgroundColor3") end
	if UI.icon then UI.icon("check", 12, T.ink or T.card, check, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4 }) end
	if UI.pressable then UI.pressable(b, 0.97) end
	b.Activated:Connect(function()
		Mod.pick(d.id)
	end)
	return { id = d.id, btn = b, box = box, stroke = stroke, chip = chip, check = check, parts = parts, name = name, desc = desc }
end

function Mod.stage(parent, order)
	local ctx = M.ctx
	local UI, T = ctx.UI, ctx.T
	local font = (ctx.Core and ctx.Core.FONT_B) or ctx.FONT_B
	local frame = UI.new("Frame", { Name = "Stage", BackgroundColor3 = T.card, Size = UDim2.new(1, 0, 0, Mod.STAGE_H + 46), LayoutOrder = order }, parent)
	UI.corner(frame, 16)
	local box = UI.new("Frame", { Name = "Big", BorderSizePixel = 0, ClipsDescendants = true, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, Mod.STAGE_H) }, frame)
	UI.corner(box, 12)
	sky(box)
	local name = UI.label(frame, { Name = "Title", Text = "", Font = font, TextSize = 13, Position = UDim2.fromOffset(12, Mod.STAGE_H + 14), Size = UDim2.new(0.4, -12, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd })
	local desc = UI.label(frame, { Name = "Desc", Text = "", TextSize = 11, TextColor3 = T.sub, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.4, 0, 0, Mod.STAGE_H + 15), Size = UDim2.new(0.6, -12, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd })
	return { frame = frame, box = box, name = name, desc = desc, parts = {}, id = nil }
end

function Mod.show(id)
	local big = M.big
	if not big or big.id == id then return end
	for _, part in ipairs(big.parts) do
		pcall(function() part.f:Destroy() end)
	end
	local d = Mod.find(id) or Mod.LIST[1]
	big.id = d.id
	big.parts = Mod.scene(big.box, d.id)
	big.name.Text = d.name
	big.desc.Text = d.desc
	Mod.play({ big.parts })
end

function Mod.render(anim)
	if not M.alive then return end
	local ctx = M.ctx
	local T = ctx.T
	local live = Mod.current()
	if not M.picked or not Mod.ready(M.picked) then M.picked = live end
	Mod.show(M.picked)
	local acc = (ctx.accentColor and ctx.accentColor()) or T.text
	local t = anim and 0.2 or 0
	for _, c in ipairs(M.cards) do
		local ready = Mod.ready(c.id)
		local picked = c.id == M.picked
		c.stroke.Color = picked and acc or T.stroke
		ctx.UI.tween(c.stroke, t, { Transparency = picked and 0 or 1 })
		c.check.Visible = c.id == live
		c.chip.Visible = not ready
		c.name.TextTransparency = ready and 0 or 0.45
		c.desc.TextTransparency = ready and 0 or 0.45
	end
	if M.useLabel then
		M.useLabel.Text = (M.picked == (ctx.S.uiDesign or "original")) and ("Using " .. Mod.nameOf(M.picked)) or ("Use " .. Mod.nameOf(M.picked))
	end
	if M.tryLabel then
		M.tryLabel.Text = (ctx.Core.designTrial ~= nil) and ("Trying " .. Mod.nameOf(ctx.Core.designTrial) .. "...") or "Try it for " .. Mod.TRY .. " seconds"
	end
end

function Mod.pick(id)
	local d = Mod.find(id)
	if not d then return end
	if not Mod.ready(id) then
		tell(d.name .. " is coming soon")
		return
	end
	M.picked = id
	Mod.render(true)
end

local function apply()
	local Core = M.ctx.Core
	if Core.applyDesign then Core.applyDesign() end
end

function Mod.try(id)
	id = id or M.picked
	local Core, S = M.ctx.Core, M.ctx.S
	if not Mod.ready(id) then return false end
	if id == (S.uiDesign or "original") and Core.designTrial == nil then
		tell("You're already using " .. Mod.nameOf(id))
		return false
	end
	M.trial += 1
	local tk = M.trial
	Core.designTrial = id
	apply()
	Mod.render(true)
	tell("Trying " .. Mod.nameOf(id) .. " for " .. Mod.TRY .. " seconds")
	task.delay(Mod.TRY, function()
		if not M.alive or M.trial ~= tk or Core.designTrial ~= id then return end
		Core.designTrial = nil
		apply()
		Mod.render(true)
		tell("Back to " .. Mod.nameOf(S.uiDesign))
	end)
	return true
end

function Mod.use(id)
	id = id or M.picked
	local Core, S = M.ctx.Core, M.ctx.S
	if not Mod.ready(id) then return false end
	M.trial += 1
	Core.designTrial = nil
	S.uiDesign = id
	if M.ctx.saveSettings then M.ctx.saveSettings() end
	apply()
	Mod.render(true)
	tell(Mod.nameOf(id) .. " is on", "success")
	return true
end

function Mod.play(sets)
	local UI = M.ctx.UI
	if not sets then
		sets = {}
		for _, c in ipairs(M.cards) do
			sets[#sets + 1] = c.parts
		end
		if M.big then sets[#sets + 1] = M.big.parts end
	end
	for _, list in ipairs(sets) do
		for _, part in ipairs(list) do
			local p = part.p
			local s = p.kind and not p.outline and Mod.from(p)
			if s then
				local f = part.f
				f.Position = UDim2.fromScale(s.x, s.y)
				f.Size = UDim2.fromScale(s.w, s.h)
				f.BackgroundTransparency = s.fade and 1 or p.alpha
				f.Rotation = s.rot or p.rot
				local style = Mod.BOUNCY[p.kind] and Enum.EasingStyle.Back or Enum.EasingStyle.Quint
				local goal = { Position = UDim2.fromScale(p.x, p.y), Size = UDim2.fromScale(p.w, p.h), BackgroundTransparency = p.alpha, Rotation = p.rot }
				if p.delay > 0 then
					task.delay(p.delay, function()
						if M.alive then UI.tween(f, Mod.GROW, goal, style, Enum.EasingDirection.Out) end
					end)
				else
					UI.tween(f, Mod.GROW, goal, style, Enum.EasingDirection.Out)
				end
			end
		end
	end
end

function Mod.visible()
	local f = M.ctx.visible
	return f == nil or f() == true
end

Mod.NOTE = "Only you can see this tab while the designs are being tested."
Mod.PHONE_NOTE = " On your phone every design has its own phone layout, and you can tap outside the hub to close it."

function Mod.noteText()
	local Core = M.ctx and M.ctx.Core
	local phone = Core and Core.mobile and Core.mobile() == true
	return Mod.NOTE .. (phone and Mod.PHONE_NOTE or "")
end

function Mod.build(v)
	local ctx = M.ctx
	local UI, S, Ctl = ctx.UI, ctx.S, ctx.Ctl
	local reg = ctx.reg or function(c)
		return c
	end
	if ctx.section then ctx.section(v, "UI Designs", 1) end
	if Ctl and Ctl.note then Ctl.note(v, 2, Mod.noteText()) end
	M.big = Mod.stage(v, 3)
	local grid = UI.new("Frame", { Name = "Designs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4 }, v)
	M.gridLayout = UI.new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, Mod.CARD_H), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	M.grid = grid
	for i, d in ipairs(Mod.LIST) do
		M.cards[#M.cards + 1] = Mod.card(grid, d, i)
	end
	if Ctl then
		reg(Ctl.choice(v, 6, "Animations", Mod.SPEEDS, function()
			return Mod.speedOf(S)
		end, function(x)
			Mod.setSpeed(S, x)
			if ctx.saveSettings then ctx.saveSettings() end
		end))
		local _, tryLabel = Ctl.action(v, 7, "Try it for " .. Mod.TRY .. " seconds", "timer", false, function()
			Mod.try(M.picked)
		end)
		local _, useLabel = Ctl.action(v, 8, "Use this design", "check", false, function()
			Mod.use(M.picked)
		end)
		M.tryLabel, M.useLabel = tryLabel, useLabel
	end
	reg({ render = function(anim)
		Mod.render(anim)
	end })
	Mod.render(false)
end

function Mod.shown()
	if M.alive then
		Mod.render(false)
		Mod.play()
	end
end

function Mod.init(ctx)
	if M.alive then Mod.destroy() end
	M.alive = true
	M.ctx = ctx
	M.cards = {}
	M.big = nil
	M.picked = nil
	M.run += 1
	local run = M.run
	if ctx.view then Mod.build(ctx.view) end
	task.spawn(function()
		while M.alive and M.run == run do
			if Mod.visible() then Mod.play() end
			task.wait(Mod.LOOP)
		end
	end)
	return Mod
end

function Mod.destroy()
	M.alive = false
	M.run += 1
	M.trial += 1
	if M.ctx and M.ctx.Core then M.ctx.Core.designTrial = nil end
	if M.grid then pcall(function() M.grid:Destroy() end) end
	if M.big then pcall(function() M.big.frame:Destroy() end) end
	M.grid = nil
	M.big = nil
	M.cards = {}
end

function Mod.parts()
	return { cards = M.cards, grid = M.grid, gridLayout = M.gridLayout, big = M.big, tryLabel = M.tryLabel, useLabel = M.useLabel, picked = M.picked }
end

return Mod
