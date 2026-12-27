extends "res://bench/ui/fenetre.gd"
## Crédits : équipe, moteur, extensions, données et images (avec les mentions que leurs licences
## demandent ; sources : textures/planete/CREDITS.md, ui/polices/*-OFL.txt et addons/*/LICENSE). Les textes défilent
## tout seuls tant que le joueur n'y touche pas.

const SECTIONS := [
	["Équipe", [["Conception, direction et développement", "L'équipe CITÉ"]]],
	["Moteur et extensions", [
		["Godot Engine 4.7", "Juan Linietsky, Ariel Manzur et les contributeurs de Godot · licence MIT · godotengine.org/license"],
		["Terrain3D", "Cory Petkovsek, Roope Palmroos et contributeurs · licence MIT"],
		["Plant Generator", "Vilém Janota · licence MIT"],
		["SimpleGrassTextured", "IcterusGames · licence MIT"],
		["SunshineClouds2", "Bonkahe"]]],
	["Polices", [
		["Alegreya Sans (Préhistoire)", "Copyright 2013 The Alegreya Sans Project Authors (github.com/huertatipografica/Alegreya-Sans) · SIL Open Font License 1.1"],
		["Source Sans 3 (Néolithique à Moyen Âge)", "Copyright 2010-2020 Adobe (www.adobe.com/), with Reserved Font Name 'Source'. All Rights Reserved. Source is a trademark of Adobe in the United States and/or other countries. · SIL Open Font License 1.1"],
		["Marcellus (Néolithique)", "Copyright (c) 2012, Brian J. Bonislawsky DBA Astigmatic (AOETI) (astigma@astigmatic.com), with Reserved Font Names Marcellus · SIL Open Font License 1.1"],
		["Cinzel (Antiquité)", "Copyright 2020 The Cinzel Project Authors (github.com/NDISCOVER/Cinzel) · SIL Open Font License 1.1"],
		["Grenze (Moyen Âge)", "Copyright 2019, The Grenze Project Authors (github.com/Omnibus-Type/Grenze) · SIL Open Font License 1.1"],
		["IM Fell English (Renaissance)", "Copyright (c) 2010, Igino Marini (mail@iginomarini.com) · SIL Open Font License 1.1"],
		["Besley (Révolution industrielle)", "Copyright 2020 The Besley Project Authors (github.com/indestructible-type/Besley) · SIL Open Font License 1.1"],
		["Courier Prime (Ère moderne)", "Copyright 2015 The Courier Prime Project Authors (github.com/quoteunquoteapps/CourierPrime). · SIL Open Font License 1.1"],
		["Jost (Ère moderne)", "Copyright 2020 The Jost Project Authors (github.com/indestructible-type) · SIL Open Font License 1.1"],
		["Saira (Ère atomique)", "Copyright 2020 The Saira Project Authors (github.com/Omnibus-Type/Saira) · SIL Open Font License 1.1"],
		["Inter (Ère numérique)", "Copyright 2020 The Inter Project Authors (github.com/rsms/inter) · SIL Open Font License 1.1"],
		["B612 (Ère orbitale)", "Copyright 2012 The B612 Project Authors (github.com/polarsys/b612) · SIL Open Font License 1.1"],
		["Barlow Semi Condensed (Ère martienne)", "Copyright 2017 The Barlow Project Authors (github.com/jpt/barlow) · SIL Open Font License 1.1"],
		["Spectral (Ère interstellaire)", "Copyright 2017 The Spectral Project Authors (github.com/productiontype/Spectral) · SIL Open Font License 1.1"],
		["Figtree (signes manquants)", "Copyright 2022 The Figtree Project Authors (github.com/erikdkennedy/figtree) · SIL Open Font License 1.1"]]],
	["Planètes et lunes", [
		["Terre : jour, lumières, nuages", "NASA · domaine public (nuages : copie du dépôt three.js, licence MIT)"],
		["Lune, Mars, Mercure, Vénus, Pluton, Io, Europe, Ganymède, Callisto, Titan, Triton : images et reliefs",
			"USGS Astrogeology Science Center / NASA · domaine public (Clementine, LRO, Viking, MGS, MESSENGER, Magellan, New Horizons, Galileo, Voyager, Cassini)"],
		["Jupiter", "Askaniy Anpilogov, d'après NASA / JPL-Caltech / SSI / SwRI / MSSS / ASI / INAF / JIRAM / Björn Jónsson · CC BY 3.0, modifiée"],
		["Saturne", "Askaniy Anpilogov, d'après NASA / JPL-Caltech / Björn Jónsson · CC BY 3.0, modifiée"],
		["Neptune", "ItzImcool, d'après NASA / JPL · CC BY 4.0, modifiée"],
		["Brume de Titan", "Gordan Ugarković, Kevin M. Gill, ShadowDragon777, AstroChara · CC BY 4.0, modifiée"],
		["", "Jupiter, Saturne, Neptune et la brume de Titan viennent de CelestiaProject / CelestiaContent. Licences : creativecommons.org/licenses/by/3.0 et creativecommons.org/licenses/by/4.0"]]],
	["Terre : lieux et altitudes", [
		["Lieux habités", "Natural Earth · domaine public"],
		["Altitudes", "Terrain Tiles (elevation-tiles-prod). ArcticDEM terrain data DEM(s) were created from DigitalGlobe, Inc., imagery and funded under National Science Foundation awards 1043681, 1559691, and 1542736 ; Australia terrain data © Commonwealth of Australia (Geoscience Australia) 2017 ; Austria terrain data © offene Daten Österreichs – Digitales Geländemodell (DGM) Österreich ; Canada terrain data contains information licensed under the Open Government Licence – Canada ; Europe terrain data produced using Copernicus data and information funded by the European Union - EU-DEM layers ; Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration ; Mexico terrain data source: INEGI, Continental relief, 2016 ; New Zealand terrain data Copyright 2011 Crown copyright (c) Land Information New Zealand and the New Zealand Government (All rights reserved) ; Norway terrain data © Kartverket ; United Kingdom terrain data © Environment Agency copyright and/or database right 2015. All rights reserved ; United States 3DEP (formerly NED) and global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey."]]],
	["Personnes", [["Marche, course, attente, travail à genoux, coups d'épée, tirs, chutes", "Universal Animation Library de Quaternius (quaternius.com) · CC0 1.0, transposée sur nos personnages"]]],
	["Ville", [["Bâtiments, rues, matériaux, planètes des systèmes au hasard", "Créés par calcul pour CITÉ"]]],
]
const VITESSE := 26.0   # unités d'interface par seconde [PI]

var _y := 0.0
var _attente := 0.0


func _init() -> void:
	super(1040.0, 620.0)


func _ready() -> void:
	titrer("Crédits", "Age Of Serenity")
	pied.add_child(Kit.bouton("Retour", fermer, 220.0, 66.0))
	corps.add_theme_constant_override("separation", 10)
	for s in SECTIONS:
		var t := Kit.titre(22, s[0], Kit.LIMBE, true)
		if corps.get_child_count() > 0:
			corps.add_child(_vide(20.0))
		corps.add_child(t)
		for l in s[1]:
			var v := Kit.pile(2)
			if l[0] != "":
				v.add_child(Kit.texte(22, l[0], Kit.TEXTE, true))
			v.add_child(Kit.texte(19, l[1], Kit.DISCRET, true))
			corps.add_child(v)
	corps.add_child(_vide(40.0))
	defil.gui_input.connect(_touche)
	defil.get_v_scroll_bar().gui_input.connect(_touche)


func _vide(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func _touche(ev: InputEvent) -> void:
	if ev is InputEventMouseButton or ev is InputEventPanGesture:
		_attente = 6.0


func ouvrir() -> void:
	_y = 0.0
	_attente = 2.5
	super()
	defil.scroll_vertical = 0


func _process(dt: float) -> void:
	if not is_visible_in_tree() or (fx and fx.reduce):
		return
	if _attente > 0.0:
		_attente -= dt
		_y = defil.scroll_vertical
		return
	_y += VITESSE * dt
	defil.scroll_vertical = int(_y)
