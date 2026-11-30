extends RefCounted
## GÉNÉRÉ par tools/xlsx_to_balance.py depuis equilibrage/equilibrage_zone_zero.xlsx :
## ne pas modifier à la main (modifier le classeur puis relancer le script).

const DATA := {
	"axe": {
		"wood": [
			{
				"cost": 0,
				"mult": 1.0,
				"target": 0.0
			},
			{
				"cost": 90,
				"mult": 1.5,
				"target": 0.0
			},
			{
				"cost": 200,
				"mult": 2.0,
				"target": 0.5
			},
			{
				"cost": 750,
				"mult": 3.0,
				"target": 0.75
			},
			{
				"cost": 1900,
				"mult": 4.0,
				"target": 1.0
			},
			{
				"cost": 4000,
				"mult": 6.0,
				"target": 1.25
			},
			{
				"cost": 8000,
				"mult": 9.0,
				"target": 1.5
			},
			{
				"cost": 16000,
				"mult": 15.0,
				"target": 2.0
			}
		],
		"stone": [
			{
				"cost": 0,
				"mult": 1.0,
				"target": 0.0
			},
			{
				"cost": 90,
				"mult": 1.5,
				"target": 0.25
			},
			{
				"cost": 250,
				"mult": 2.0,
				"target": 0.5
			},
			{
				"cost": 750,
				"mult": 3.0,
				"target": 0.75
			},
			{
				"cost": 1900,
				"mult": 4.0,
				"target": 1.0
			},
			{
				"cost": 4000,
				"mult": 6.0,
				"target": 1.25
			},
			{
				"cost": 8000,
				"mult": 9.0,
				"target": 1.5
			},
			{
				"cost": 16000,
				"mult": 15.0,
				"target": 2.0
			}
		],
		"stone_unlock": 3,
		"wood_per_hit": 1,
		"wood_fell": 10,
		"stone_per_hit": 1,
		"stone_break": 10,
		"spots": 3
	},
	"player": {
		"max_hp": 100,
		"lives": 5,
		"walk": 6.5,
		"sprint": 10,
		"jump": 7.5,
		"start_wood": 0,
		"start_stone": 0,
		"wood_stone_max": 100000,
		"res_max": 9999,
		"tokens_per_wave": 1,
		"wood_per_wave": 50,
		"wood_zone1": 500
	},
	"skills": [
		{
			"id": "F1",
			"branch": "farm",
			"parent": "",
			"name": "BÛCHERON",
			"desc": "+25 % de bois récolté.",
			"stat": "trees",
			"need": 15,
			"tokens": 1
		},
		{
			"id": "F2",
			"branch": "farm",
			"parent": "F1",
			"name": "TAILLEUR",
			"desc": "+25 % de pierre récoltée.",
			"stat": "rocks",
			"need": 12,
			"tokens": 1
		},
		{
			"id": "F3",
			"branch": "farm",
			"parent": "F1",
			"name": "HACHE VIVE",
			"desc": "La hache frappe 20 % plus vite.",
			"stat": "targets",
			"need": 25,
			"tokens": 1
		},
		{
			"id": "F4",
			"branch": "farm",
			"parent": "F2",
			"name": "ABONDANCE",
			"desc": "+50 % de bois et de pierre (en plus des autres bonus).",
			"stat": "harvested",
			"need": 5000,
			"tokens": 1
		},
		{
			"id": "F11",
			"branch": "farm",
			"parent": "F4",
			"name": "ABONDANCE +",
			"desc": "+100 % de bois et de pierre (en plus des autres bonus).",
			"stat": "harvested",
			"need": 25000,
			"tokens": 2
		},
		{
			"id": "F6",
			"branch": "farm",
			"parent": "F2",
			"name": "FERRAILLEUR",
			"desc": "Ramasser une pièce : 25 % de chance d'en gagner une de plus.",
			"stat": "coins",
			"need": 30,
			"tokens": 1
		},
		{
			"id": "F10",
			"branch": "farm",
			"parent": "F6",
			"name": "FERRAILLEUR+",
			"desc": "Ramasser une pièce : 75 % de chance d'en gagner une de plus.",
			"stat": "coins",
			"need": 100,
			"tokens": 2
		},
		{
			"id": "F5",
			"branch": "farm",
			"parent": "F3",
			"name": "ŒIL DU FORESTIER",
			"desc": "Toucher une cible de récolte rapporte +50 % de plus sur ce coup.",
			"stat": "targets",
			"need": 75,
			"tokens": 1
		},
		{
			"id": "F7",
			"branch": "farm",
			"parent": "F1",
			"name": "SÈVE MAGIQUE",
			"desc": "Arbre / rocher / nuage magique : 50 % de chance d'un bois / d'une pierre magique en plus (le nuage magique reste à 1).",
			"stat": "magic",
			"need": 4,
			"tokens": 3
		},
		{
			"id": "F8",
			"branch": "farm",
			"parent": "F5",
			"name": "ARCHITECTE",
			"desc": "Constructions et réparations 20 % moins chères (bois / pierre).",
			"stat": "built",
			"need": 150,
			"tokens": 1
		},
		{
			"id": "F9",
			"branch": "farm",
			"parent": "F4",
			"name": "CHAROGNARD",
			"desc": "Ramasser des os : 25 % de chance d'en obtenir un de plus.",
			"stat": "bones",
			"need": 50,
			"tokens": 1
		},
		{
			"id": "F12",
			"branch": "farm",
			"parent": "F9",
			"name": "CHAROGNARD +",
			"desc": "Ramasser des os : 75 % de chance d'en obtenir un de plus.",
			"stat": "bones",
			"need": 200,
			"tokens": 2
		},
		{
			"id": "A1",
			"branch": "attack",
			"parent": "",
			"name": "ENTRAÎNEMENT",
			"desc": "+10 % de dégâts avec toutes les armes.",
			"stat": "kills",
			"need": 25,
			"tokens": 1
		},
		{
			"id": "A2",
			"branch": "attack",
			"parent": "A1",
			"name": "TIREUR",
			"desc": "+15 % de dégâts avec toutes les armes.",
			"stat": "kills",
			"need": 75,
			"tokens": 1
		},
		{
			"id": "A10",
			"branch": "attack",
			"parent": "A2",
			"name": "TIREUR +",
			"desc": "+30 % de dégâts avec toutes les armes.",
			"stat": "kills",
			"need": 200,
			"tokens": 2
		},
		{
			"id": "A3",
			"branch": "attack",
			"parent": "A1",
			"name": "BRAS DE FER",
			"desc": "+500 % de dégâts de hache contre les squelettes.",
			"stat": "kills_axe",
			"need": 5,
			"tokens": 1
		},
		{
			"id": "A4",
			"branch": "attack",
			"parent": "A2",
			"name": "MAIN SÛRE",
			"desc": "Rechargement 25 % plus rapide.",
			"stat": "kills_gun",
			"need": 150,
			"tokens": 1
		},
		{
			"id": "A5",
			"branch": "attack",
			"parent": "A2",
			"name": "TÊTE FROIDE",
			"desc": "Tirs à la tête ×2,5 au lieu de ×2.",
			"stat": "headshots",
			"need": 100,
			"tokens": 1
		},
		{
			"id": "A6",
			"branch": "attack",
			"parent": "A3",
			"name": "CHOC AMPLIFIÉ",
			"desc": "Onde de choc : +2 m de portée et +15 % de dégâts.",
			"stat": "kills_shock",
			"need": 50,
			"tokens": 1
		},
		{
			"id": "A7",
			"branch": "attack",
			"parent": "A4",
			"name": "BOULE DE FEU",
			"desc": "Compétence (C / croix gauche hors construction) : boule de feu, 800 dégâts zone de 5m  puis brûlure 5 s sur zone de 2,5m (150 dégâts/s). Recharge 25 s.",
			"stat": "boss_kills",
			"need": 5,
			"tokens": 1
		},
		{
			"id": "A8",
			"branch": "attack",
			"parent": "A5",
			"name": "EXÉCUTION",
			"desc": "+30 % de dégâts contre les ennemis sous 30 % de PV.",
			"stat": "kills",
			"need": 300,
			"tokens": 1
		},
		{
			"id": "A9",
			"branch": "attack",
			"parent": "A7",
			"name": "FOURNAISE",
			"desc": "Double les portées de la boule de feu (10m explosion / 5m brulure) + 50% de dégats",
			"stat": "kills_fire",
			"need": 50,
			"tokens": 2
		},
		{
			"id": "A11",
			"branch": "attack",
			"parent": "A1",
			"name": "MAITRE D'ARME",
			"desc": "Cout matériaux d'amélioration d'arme -10%(change rien pour cout version de dieu)",
			"stat": "weapon_upgrades",
			"need": 10,
			"tokens": 1
		},
		{
			"id": "A12",
			"branch": "attack",
			"parent": "A11",
			"name": "MAITRE D'ARME +",
			"desc": "Cout matériaux d'amélioration d'arme -25% (change rien pour cout version de dieu)",
			"stat": "weapon_upgrades",
			"need": 30,
			"tokens": 2
		},
		{
			"id": "A13",
			"branch": "attack",
			"parent": "A12",
			"name": "MAITRE D'ARME ++",
			"desc": "Cout matériaux d'amélioration d'arme -50% (Variantes de Dieu à 3/3/3 bois magique/ pierre magique et nuage magique)",
			"stat": "weapon_upgrades",
			"need": 80,
			"tokens": 3
		},
		{
			"id": "D1",
			"branch": "defense",
			"parent": "",
			"name": "ENDURANCE",
			"desc": "+20 PV maximum.",
			"stat": "waves",
			"need": 3,
			"tokens": 1
		},
		{
			"id": "D10",
			"branch": "defense",
			"parent": "D1",
			"name": "ENDURANCE +",
			"desc": "+30 PV maximum.",
			"stat": "nohit_best",
			"need": 300,
			"tokens": 2
		},
		{
			"id": "D2",
			"branch": "defense",
			"parent": "D1",
			"name": "PEAU DURE",
			"desc": "10 % de dégâts subis en moins.",
			"stat": "dmg_taken",
			"need": 300,
			"tokens": 1
		},
		{
			"id": "D3",
			"branch": "defense",
			"parent": "D1",
			"name": "AGILITÉ",
			"desc": "+10 % de vitesse de déplacement.",
			"stat": "distance",
			"need": 2000,
			"tokens": 1
		},
		{
			"id": "D4",
			"branch": "defense",
			"parent": "D2",
			"name": "BOUCLIER",
			"desc": "Bouclier de 10 PV : il encaisse les coups avant la vie et se recharge en 10 s après 2 s sans être touché.",
			"stat": "dmg_taken",
			"need": 1000,
			"tokens": 1
		},
		{
			"id": "D5",
			"branch": "defense",
			"parent": "D2",
			"name": "SECOND SOUFFLE",
			"desc": "Régénère 2 PV/s après 5 s sans être touché.",
			"stat": "waves",
			"need": 8,
			"tokens": 1
		},
		{
			"id": "D6",
			"branch": "defense",
			"parent": "D3",
			"name": "ESQUIVE",
			"desc": "10 % de chance d'esquiver complètement un coup.",
			"stat": "distance",
			"need": 5000,
			"tokens": 1
		},
		{
			"id": "D7",
			"branch": "defense",
			"parent": "D4",
			"name": "REMPART",
			"desc": "Le bouclier passe à 25 PV.",
			"stat": "shield_absorbed",
			"need": 100,
			"tokens": 1
		},
		{
			"id": "D8",
			"branch": "defense",
			"parent": "D5",
			"name": "RENAISSANCE",
			"desc": "Revenir après une mort : 10 s d'invulnérabilité (au lieu de 5) et recul plus fort.",
			"stat": "revives",
			"need": 2,
			"tokens": 1
		},
		{
			"id": "D9",
			"branch": "defense",
			"parent": "D7",
			"name": "VIE BONUS",
			"desc": "+1 vie (immédiatement).",
			"stat": "waves",
			"need": 20,
			"tokens": 1
		},
		{
			"id": "D11",
			"branch": "defense",
			"parent": "D9",
			"name": "VIE BONUS +",
			"desc": "Récupère 1 vie toute les 3 minutes",
			"stat": "waves",
			"need": 35,
			"tokens": 3
		},
		{
			"id": "D12",
			"branch": "defense",
			"parent": "D1",
			"name": "PRESSÉ",
			"desc": "+20% temps entre les manches",
			"stat": "launch_50",
			"need": 3,
			"tokens": 1
		},
		{
			"id": "D13",
			"branch": "defense",
			"parent": "D12",
			"name": "PRESSÉ +",
			"desc": "+50% temps entre les manches",
			"stat": "launch_60",
			"need": 5,
			"tokens": 2
		}
	],
	"weapons": {
		"pistol": {
			"name": "Pistolet",
			"damage": 20.0,
			"interval": 0.3,
			"mag": 10,
			"reload": 1.2,
			"targets": 1,
			"head": 2.0,
			"craft": {},
			"branches": [
				{
					"name": "Cadence de tir",
					"type": "cadence_%",
					"levels": [
						{
							"v1": 0.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.03,
							"v2": 0.0,
							"cost": {
								"wood": 20
							}
						},
						{
							"v1": 0.07,
							"v2": 0.0,
							"cost": {
								"wood": 70
							}
						},
						{
							"v1": 0.12,
							"v2": 0.0,
							"cost": {
								"wood": 150
							}
						},
						{
							"v1": 0.2,
							"v2": 0.0,
							"cost": {
								"wood": 300
							}
						},
						{
							"v1": 0.3,
							"v2": 0.0,
							"cost": {
								"wood": 500,
								"stone": 10
							}
						},
						{
							"v1": 0.45,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 50
							}
						},
						{
							"v1": 0.65,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 300
							}
						},
						{
							"v1": 1.0,
							"v2": 0.0,
							"cost": {
								"wood": 2500,
								"stone": 600,
								"coins": 10
							}
						}
					]
				},
				{
					"name": "Dégâts par balle",
					"type": "degats_%",
					"levels": [
						{
							"v1": 0.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.2,
							"v2": 0.0,
							"cost": {
								"wood": 20
							}
						},
						{
							"v1": 0.5,
							"v2": 0.0,
							"cost": {
								"wood": 70
							}
						},
						{
							"v1": 0.9,
							"v2": 0.0,
							"cost": {
								"wood": 150
							}
						},
						{
							"v1": 1.5,
							"v2": 0.0,
							"cost": {
								"wood": 300
							}
						},
						{
							"v1": 2.2,
							"v2": 0.0,
							"cost": {
								"wood": 500,
								"stone": 10
							}
						},
						{
							"v1": 3.2,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 50
							}
						},
						{
							"v1": 5.0,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 300
							}
						},
						{
							"v1": 8.0,
							"v2": 0.0,
							"cost": {
								"wood": 2500,
								"stone": 600,
								"coins": 10
							}
						}
					]
				},
				{
					"name": "Chargeur et rechargement",
					"type": "chargeur",
					"levels": [
						{
							"v1": 10.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 12.0,
							"v2": 0.0,
							"cost": {
								"wood": 20
							}
						},
						{
							"v1": 12.0,
							"v2": 0.05,
							"cost": {
								"wood": 70
							}
						},
						{
							"v1": 14.0,
							"v2": 0.05,
							"cost": {
								"wood": 150
							}
						},
						{
							"v1": 16.0,
							"v2": 0.1,
							"cost": {
								"wood": 300
							}
						},
						{
							"v1": 18.0,
							"v2": 0.12,
							"cost": {
								"wood": 500,
								"stone": 10
							}
						},
						{
							"v1": 20.0,
							"v2": 0.15,
							"cost": {
								"wood": 800,
								"stone": 50
							}
						},
						{
							"v1": 22.0,
							"v2": 0.25,
							"cost": {
								"wood": 1200,
								"stone": 300
							}
						},
						{
							"v1": 26.0,
							"v2": 0.5,
							"cost": {
								"wood": 2500,
								"stone": 600,
								"coins": 10
							}
						}
					]
				},
				{
					"name": "Défense (arme en main)",
					"type": "defense_%",
					"levels": [
						{
							"v1": 0.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.05,
							"v2": 0.0,
							"cost": {
								"wood": 20
							}
						},
						{
							"v1": 0.1,
							"v2": 0.0,
							"cost": {
								"wood": 70
							}
						},
						{
							"v1": 0.15,
							"v2": 0.0,
							"cost": {
								"wood": 150
							}
						},
						{
							"v1": 0.2,
							"v2": 0.0,
							"cost": {
								"wood": 300
							}
						},
						{
							"v1": 0.25,
							"v2": 0.0,
							"cost": {
								"wood": 500,
								"stone": 10
							}
						},
						{
							"v1": 0.3,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 50
							}
						},
						{
							"v1": 0.35,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 300
							}
						},
						{
							"v1": 0.4,
							"v2": 0.0,
							"cost": {
								"wood": 2500,
								"stone": 600,
								"coins": 10
							}
						}
					]
				}
			]
		},
		"rifle": {
			"name": "Fusil d'assaut",
			"damage": 30.0,
			"interval": 0.35,
			"mag": 25,
			"reload": 1.6,
			"targets": 1,
			"head": 2.0,
			"craft": {},
			"branches": [
				{
					"name": "Cadence de tir",
					"type": "cadence_%",
					"levels": [
						{
							"v1": 0.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.1,
							"v2": 0.0,
							"cost": {
								"wood": 600
							}
						},
						{
							"v1": 0.2,
							"v2": 0.0,
							"cost": {
								"wood": 1500
							}
						},
						{
							"v1": 0.3,
							"v2": 0.0,
							"cost": {
								"wood": 1500,
								"stone": 100
							}
						},
						{
							"v1": 0.5,
							"v2": 0.0,
							"cost": {
								"wood": 2000,
								"stone": 300
							}
						},
						{
							"v1": 0.7,
							"v2": 0.0,
							"cost": {
								"wood": 2800,
								"stone": 600
							}
						},
						{
							"v1": 0.9,
							"v2": 0.0,
							"cost": {
								"wood": 4500,
								"stone": 800,
								"coins": 10
							}
						},
						{
							"v1": 1.2,
							"v2": 0.0,
							"cost": {
								"wood": 6000,
								"stone": 1000,
								"coins": 15,
								"big_bone": 1
							}
						},
						{
							"v1": 1.5,
							"v2": 0.0,
							"cost": {
								"wood": 8000,
								"stone": 1200,
								"coins": 20,
								"big_bone": 1
							}
						}
					]
				},
				{
					"name": "Dégâts par balle",
					"type": "degats_%",
					"levels": [
						{
							"v1": 0.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.1,
							"v2": 0.0,
							"cost": {
								"wood": 600
							}
						},
						{
							"v1": 0.3,
							"v2": 0.0,
							"cost": {
								"wood": 1500
							}
						},
						{
							"v1": 0.7,
							"v2": 0.0,
							"cost": {
								"wood": 1500,
								"stone": 100
							}
						},
						{
							"v1": 1.3,
							"v2": 0.0,
							"cost": {
								"wood": 2000,
								"stone": 300
							}
						},
						{
							"v1": 2.0,
							"v2": 0.0,
							"cost": {
								"wood": 2800,
								"stone": 600
							}
						},
						{
							"v1": 2.9,
							"v2": 0.0,
							"cost": {
								"wood": 4500,
								"stone": 800,
								"coins": 10
							}
						},
						{
							"v1": 3.8,
							"v2": 0.0,
							"cost": {
								"wood": 6000,
								"stone": 1000,
								"coins": 15,
								"big_bone": 1
							}
						},
						{
							"v1": 5.0,
							"v2": 0.0,
							"cost": {
								"wood": 8000,
								"stone": 1200,
								"coins": 20,
								"big_bone": 1
							}
						}
					]
				},
				{
					"name": "Chargeur et rechargement",
					"type": "chargeur",
					"levels": [
						{
							"v1": 27.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 32.0,
							"v2": 0.0,
							"cost": {
								"wood": 600
							}
						},
						{
							"v1": 32.0,
							"v2": 0.05,
							"cost": {
								"wood": 1500
							}
						},
						{
							"v1": 36.0,
							"v2": 0.05,
							"cost": {
								"wood": 1500,
								"stone": 100
							}
						},
						{
							"v1": 36.0,
							"v2": 0.1,
							"cost": {
								"wood": 2000,
								"stone": 300
							}
						},
						{
							"v1": 41.0,
							"v2": 0.12,
							"cost": {
								"wood": 2800,
								"stone": 600
							}
						},
						{
							"v1": 45.0,
							"v2": 0.15,
							"cost": {
								"wood": 4500,
								"stone": 800,
								"coins": 10
							}
						},
						{
							"v1": 50.0,
							"v2": 0.25,
							"cost": {
								"wood": 6000,
								"stone": 1000,
								"coins": 15,
								"big_bone": 1
							}
						},
						{
							"v1": 60.0,
							"v2": 0.5,
							"cost": {
								"wood": 8000,
								"stone": 1200,
								"coins": 20,
								"big_bone": 1
							}
						}
					]
				},
				{
					"name": "Défense (arme en main)",
					"type": "defense_%",
					"levels": [
						{
							"v1": 0.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.05,
							"v2": 0.0,
							"cost": {
								"wood": 600
							}
						},
						{
							"v1": 0.1,
							"v2": 0.0,
							"cost": {
								"wood": 1500
							}
						},
						{
							"v1": 0.15,
							"v2": 0.0,
							"cost": {
								"wood": 1500,
								"stone": 100
							}
						},
						{
							"v1": 0.2,
							"v2": 0.0,
							"cost": {
								"wood": 2000,
								"stone": 300
							}
						},
						{
							"v1": 0.25,
							"v2": 0.0,
							"cost": {
								"wood": 2800,
								"stone": 600
							}
						},
						{
							"v1": 0.3,
							"v2": 0.0,
							"cost": {
								"wood": 4500,
								"stone": 800,
								"coins": 10
							}
						},
						{
							"v1": 0.35,
							"v2": 0.0,
							"cost": {
								"wood": 6000,
								"stone": 1000,
								"coins": 15,
								"big_bone": 1
							}
						},
						{
							"v1": 0.4,
							"v2": 0.0,
							"cost": {
								"wood": 8000,
								"stone": 1200,
								"coins": 20,
								"big_bone": 1
							}
						}
					]
				}
			]
		},
		"cryo": {
			"name": "Canon cryo",
			"damage": 38.0,
			"interval": 0.1,
			"mag": 0,
			"reload": 0.0,
			"targets": 1,
			"head": 1.0,
			"craft": {
				"wood": 1500,
				"stone": 800,
				"magic_wood": 5,
				"magic_stone": 3
			},
			"branches": [
				{
					"name": "Ralentissement (à 10 statuts)",
					"type": "ralent_%",
					"levels": [
						{
							"v1": 0.3,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.3125,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 400,
								"coins": 10
							}
						},
						{
							"v1": 0.325,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 700,
								"coins": 15
							}
						},
						{
							"v1": 0.3375,
							"v2": 0.0,
							"cost": {
								"wood": 1700,
								"stone": 1000,
								"coins": 20
							}
						},
						{
							"v1": 0.35,
							"v2": 0.0,
							"cost": {
								"wood": 2200,
								"stone": 1400,
								"coins": 25
							}
						},
						{
							"v1": 0.3625,
							"v2": 0.0,
							"cost": {
								"wood": 2800,
								"stone": 1800,
								"coins": 30
							}
						},
						{
							"v1": 0.375,
							"v2": 0.0,
							"cost": {
								"wood": 3500,
								"stone": 2300,
								"coins": 40
							}
						},
						{
							"v1": 0.3875,
							"v2": 0.0,
							"cost": {
								"wood": 4300,
								"stone": 2900,
								"coins": 50
							}
						},
						{
							"v1": 0.4,
							"v2": 0.0,
							"cost": {
								"wood": 5200,
								"stone": 3600,
								"coins": 60
							}
						}
					]
				},
				{
					"name": "Dégâts",
					"type": "degats_x",
					"levels": [
						{
							"v1": 1.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 1.1,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 400,
								"coins": 10
							}
						},
						{
							"v1": 1.2,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 700,
								"coins": 15
							}
						},
						{
							"v1": 1.4,
							"v2": 0.0,
							"cost": {
								"wood": 1700,
								"stone": 1000,
								"coins": 20
							}
						},
						{
							"v1": 1.7,
							"v2": 0.0,
							"cost": {
								"wood": 2200,
								"stone": 1400,
								"coins": 25
							}
						},
						{
							"v1": 2.0,
							"v2": 0.0,
							"cost": {
								"wood": 2800,
								"stone": 1800,
								"coins": 30
							}
						},
						{
							"v1": 2.4,
							"v2": 0.0,
							"cost": {
								"wood": 3500,
								"stone": 2300,
								"coins": 40
							}
						},
						{
							"v1": 2.9,
							"v2": 0.0,
							"cost": {
								"wood": 4300,
								"stone": 2900,
								"coins": 50
							}
						},
						{
							"v1": 4.0,
							"v2": 0.0,
							"cost": {
								"wood": 5200,
								"stone": 3600,
								"coins": 60
							}
						}
					]
				},
				{
					"name": "Vulnérabilité (à 10 statuts)",
					"type": "vuln_%",
					"levels": [
						{
							"v1": 0.3,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.3875,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 400,
								"coins": 10
							}
						},
						{
							"v1": 0.475,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 700,
								"coins": 15
							}
						},
						{
							"v1": 0.5625,
							"v2": 0.0,
							"cost": {
								"wood": 1700,
								"stone": 1000,
								"coins": 20
							}
						},
						{
							"v1": 0.65,
							"v2": 0.0,
							"cost": {
								"wood": 2200,
								"stone": 1400,
								"coins": 25
							}
						},
						{
							"v1": 0.7375,
							"v2": 0.0,
							"cost": {
								"wood": 2800,
								"stone": 1800,
								"coins": 30
							}
						},
						{
							"v1": 0.825,
							"v2": 0.0,
							"cost": {
								"wood": 3500,
								"stone": 2300,
								"coins": 40
							}
						},
						{
							"v1": 0.9125,
							"v2": 0.0,
							"cost": {
								"wood": 4300,
								"stone": 2900,
								"coins": 50
							}
						},
						{
							"v1": 1.0,
							"v2": 0.0,
							"cost": {
								"wood": 5200,
								"stone": 3600,
								"coins": 60
							}
						}
					]
				},
				{
					"name": "Durée d'un statut de glace",
					"type": "duree_s",
					"levels": [
						{
							"v1": 1.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 1.25,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 400,
								"coins": 10
							}
						},
						{
							"v1": 1.5,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 700,
								"coins": 15
							}
						},
						{
							"v1": 1.75,
							"v2": 0.0,
							"cost": {
								"wood": 1700,
								"stone": 1000,
								"coins": 20
							}
						},
						{
							"v1": 2.0,
							"v2": 0.0,
							"cost": {
								"wood": 2200,
								"stone": 1400,
								"coins": 25
							}
						},
						{
							"v1": 2.25,
							"v2": 0.0,
							"cost": {
								"wood": 2800,
								"stone": 1800,
								"coins": 30
							}
						},
						{
							"v1": 2.5,
							"v2": 0.0,
							"cost": {
								"wood": 3500,
								"stone": 2300,
								"coins": 40
							}
						},
						{
							"v1": 2.75,
							"v2": 0.0,
							"cost": {
								"wood": 4300,
								"stone": 2900,
								"coins": 50
							}
						},
						{
							"v1": 3.0,
							"v2": 0.0,
							"cost": {
								"wood": 5200,
								"stone": 3600,
								"coins": 60
							}
						}
					]
				}
			]
		},
		"shock": {
			"name": "Onde de choc",
			"damage": 250.0,
			"interval": 4.0,
			"mag": 0,
			"reload": 0.0,
			"targets": 1,
			"head": 1.0,
			"craft": {
				"wood": 2000,
				"stone": 1000,
				"bone": 30
			},
			"branches": [
				{
					"name": "Dégâts",
					"type": "degats_abs",
					"levels": [
						{
							"v1": 250.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 285.0,
							"v2": 0.0,
							"cost": {
								"wood": 300,
								"stone": 10,
								"bone": 5
							}
						},
						{
							"v1": 320.0,
							"v2": 0.0,
							"cost": {
								"wood": 500,
								"stone": 50,
								"bone": 5
							}
						},
						{
							"v1": 355.0,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 90,
								"bone": 8
							}
						},
						{
							"v1": 390.0,
							"v2": 0.0,
							"cost": {
								"wood": 1300,
								"stone": 120,
								"bone": 10
							}
						},
						{
							"v1": 425.0,
							"v2": 0.0,
							"cost": {
								"wood": 1500,
								"stone": 300,
								"coins": 1,
								"bone": 12
							}
						},
						{
							"v1": 460.0,
							"v2": 0.0,
							"cost": {
								"wood": 2000,
								"stone": 400,
								"coins": 2,
								"bone": 15
							}
						},
						{
							"v1": 495.0,
							"v2": 0.0,
							"cost": {
								"wood": 2500,
								"stone": 550,
								"coins": 3,
								"bone": 18
							}
						},
						{
							"v1": 530.0,
							"v2": 0.0,
							"cost": {
								"wood": 3000,
								"stone": 800,
								"coins": 4,
								"bone": 22
							}
						},
						{
							"v1": 565.0,
							"v2": 0.0,
							"cost": {
								"wood": 5000,
								"stone": 1000,
								"coins": 5,
								"bone": 26
							}
						},
						{
							"v1": 600.0,
							"v2": 0.0,
							"cost": {
								"wood": 8000,
								"stone": 1500,
								"coins": 8,
								"bone": 30,
								"big_bone": 1
							}
						}
					]
				},
				{
					"name": "Rechargement",
					"type": "delai_s",
					"levels": [
						{
							"v1": 4.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 3.8,
							"v2": 0.0,
							"cost": {
								"wood": 600,
								"stone": 300,
								"bone": 10
							}
						},
						{
							"v1": 3.5,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 600,
								"bone": 20
							}
						},
						{
							"v1": 2.9,
							"v2": 0.0,
							"cost": {
								"wood": 2000,
								"stone": 1000,
								"coins": 2,
								"bone": 30
							}
						},
						{
							"v1": 2.0,
							"v2": 0.0,
							"cost": {
								"wood": 3500,
								"stone": 1500,
								"coins": 5,
								"bone": 40,
								"big_bone": 1
							}
						}
					]
				},
				{
					"name": "Portée",
					"type": "portee_m",
					"levels": [
						{
							"v1": 6.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 6.5,
							"v2": 0.0,
							"cost": {
								"wood": 200,
								"stone": 10,
								"bone": 6
							}
						},
						{
							"v1": 7.0,
							"v2": 0.0,
							"cost": {
								"wood": 500,
								"stone": 60,
								"bone": 10
							}
						},
						{
							"v1": 7.5,
							"v2": 0.0,
							"cost": {
								"wood": 1000,
								"stone": 100,
								"bone": 14
							}
						},
						{
							"v1": 8.5,
							"v2": 0.0,
							"cost": {
								"wood": 2000,
								"stone": 160,
								"coins": 1,
								"bone": 18
							}
						},
						{
							"v1": 10.0,
							"v2": 0.0,
							"cost": {
								"wood": 3000,
								"stone": 250,
								"coins": 5,
								"bone": 24,
								"big_bone": 1
							}
						},
						{
							"v1": 12.0,
							"v2": 0.0,
							"cost": {
								"wood": 5000,
								"stone": 500,
								"coins": 10,
								"bone": 30,
								"big_bone": 2
							}
						}
					]
				}
			]
		},
		"sniper": {
			"name": "Fusil de précision",
			"damage": 175.0,
			"interval": 1.6,
			"mag": 0,
			"reload": 0.0,
			"targets": 1,
			"head": 3.0,
			"craft": {
				"wood": 2000,
				"stone": 1000,
				"arrow_bone": 15
			},
			"branches": [
				{
					"name": "Réarmement",
					"type": "delai_s",
					"levels": [
						{
							"v1": 2.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 1.9,
							"v2": 0.0,
							"cost": {
								"wood": 400,
								"stone": 50,
								"arrow_bone": 1
							}
						},
						{
							"v1": 1.8,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 100,
								"bone": 1,
								"arrow_bone": 2
							}
						},
						{
							"v1": 1.7,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 150,
								"bone": 2,
								"arrow_bone": 2
							}
						},
						{
							"v1": 1.6,
							"v2": 0.0,
							"cost": {
								"wood": 1600,
								"stone": 200,
								"bone": 3,
								"arrow_bone": 3
							}
						},
						{
							"v1": 1.5,
							"v2": 0.0,
							"cost": {
								"wood": 2000,
								"stone": 300,
								"bone": 4,
								"arrow_bone": 3
							}
						},
						{
							"v1": 1.4,
							"v2": 0.0,
							"cost": {
								"wood": 2500,
								"stone": 500,
								"bone": 5,
								"arrow_bone": 4
							}
						},
						{
							"v1": 1.2,
							"v2": 0.0,
							"cost": {
								"wood": 3200,
								"stone": 1000,
								"bone": 5,
								"arrow_bone": 5
							}
						},
						{
							"v1": 1.0,
							"v2": 0.0,
							"cost": {
								"wood": 5500,
								"stone": 2000,
								"coins": 20,
								"bone": 6,
								"arrow_bone": 6,
								"big_bone": 1
							}
						}
					]
				},
				{
					"name": "Dégâts de base",
					"type": "degats_abs",
					"levels": [
						{
							"v1": 175.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 190.0,
							"v2": 0.0,
							"cost": {
								"wood": 400,
								"stone": 50,
								"arrow_bone": 1
							}
						},
						{
							"v1": 210.0,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 100,
								"bone": 1,
								"arrow_bone": 2
							}
						},
						{
							"v1": 240.0,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 150,
								"bone": 2,
								"arrow_bone": 2
							}
						},
						{
							"v1": 280.0,
							"v2": 0.0,
							"cost": {
								"wood": 1600,
								"stone": 200,
								"bone": 3,
								"arrow_bone": 3
							}
						},
						{
							"v1": 330.0,
							"v2": 0.0,
							"cost": {
								"wood": 2000,
								"stone": 300,
								"bone": 4,
								"arrow_bone": 3
							}
						},
						{
							"v1": 390.0,
							"v2": 0.0,
							"cost": {
								"wood": 2500,
								"stone": 500,
								"bone": 5,
								"arrow_bone": 4
							}
						},
						{
							"v1": 440.0,
							"v2": 0.0,
							"cost": {
								"wood": 3200,
								"stone": 1000,
								"bone": 5,
								"arrow_bone": 5
							}
						},
						{
							"v1": 520.0,
							"v2": 0.0,
							"cost": {
								"wood": 5500,
								"stone": 2000,
								"coins": 20,
								"bone": 6,
								"arrow_bone": 6,
								"big_bone": 1
							}
						}
					]
				},
				{
					"name": "Multiplicateur tir à la tête",
					"type": "tete_x",
					"levels": [
						{
							"v1": 3.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 3.1,
							"v2": 0.0,
							"cost": {
								"wood": 400,
								"stone": 50,
								"arrow_bone": 1
							}
						},
						{
							"v1": 3.2,
							"v2": 0.0,
							"cost": {
								"wood": 800,
								"stone": 100,
								"bone": 1,
								"arrow_bone": 2
							}
						},
						{
							"v1": 3.4,
							"v2": 0.0,
							"cost": {
								"wood": 1200,
								"stone": 150,
								"bone": 2,
								"arrow_bone": 2
							}
						},
						{
							"v1": 3.6,
							"v2": 0.0,
							"cost": {
								"wood": 1600,
								"stone": 200,
								"bone": 3,
								"arrow_bone": 3
							}
						},
						{
							"v1": 3.85,
							"v2": 0.0,
							"cost": {
								"wood": 2000,
								"stone": 300,
								"bone": 4,
								"arrow_bone": 3
							}
						},
						{
							"v1": 4.1,
							"v2": 0.0,
							"cost": {
								"wood": 2500,
								"stone": 500,
								"bone": 5,
								"arrow_bone": 4
							}
						},
						{
							"v1": 4.5,
							"v2": 0.0,
							"cost": {
								"wood": 3200,
								"stone": 1000,
								"bone": 5,
								"arrow_bone": 5
							}
						},
						{
							"v1": 5.0,
							"v2": 0.0,
							"cost": {
								"wood": 5500,
								"stone": 2000,
								"coins": 20,
								"bone": 6,
								"arrow_bone": 6,
								"big_bone": 1
							}
						}
					]
				},
				{
					"name": "Défense (arme en main)",
					"type": "defense_%",
					"levels": [
						{
							"v1": 0.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.05,
							"v2": 0.0,
							"cost": {
								"wood": 400,
								"stone": 150,
								"arrow_bone": 1
							}
						},
						{
							"v1": 0.1,
							"v2": 0.0,
							"cost": {
								"wood": 700,
								"stone": 300,
								"arrow_bone": 2
							}
						},
						{
							"v1": 0.15,
							"v2": 0.0,
							"cost": {
								"wood": 1000,
								"stone": 450,
								"arrow_bone": 2
							}
						},
						{
							"v1": 0.2,
							"v2": 0.0,
							"cost": {
								"wood": 1400,
								"stone": 650,
								"coins": 1,
								"arrow_bone": 3
							}
						},
						{
							"v1": 0.25,
							"v2": 0.0,
							"cost": {
								"wood": 1900,
								"stone": 900,
								"coins": 2,
								"arrow_bone": 3
							}
						},
						{
							"v1": 0.3,
							"v2": 0.0,
							"cost": {
								"wood": 2500,
								"stone": 1200,
								"coins": 3,
								"arrow_bone": 4
							}
						},
						{
							"v1": 0.35,
							"v2": 0.0,
							"cost": {
								"wood": 3200,
								"stone": 1500,
								"coins": 4,
								"arrow_bone": 5
							}
						},
						{
							"v1": 0.4,
							"v2": 0.0,
							"cost": {
								"wood": 4000,
								"stone": 1900,
								"coins": 10,
								"arrow_bone": 6,
								"big_bone": 1
							}
						}
					]
				}
			]
		},
		"zeus": {
			"name": "Éclair de Zeus",
			"damage": 3000.0,
			"interval": 1.5,
			"mag": 0,
			"reload": 0.0,
			"targets": 7,
			"head": 1.0,
			"craft": {
				"magic_wood": 3,
				"magic_stone": 3,
				"magic_cloud": 5
			},
			"branches": [
				{
					"name": "Nombre de cibles",
					"type": "cibles",
					"levels": [
						{
							"v1": 7.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 8.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 1
							}
						},
						{
							"v1": 10.0,
							"v2": 0.0,
							"cost": {
								"magic_stone": 1
							}
						},
						{
							"v1": 11.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 2
							}
						},
						{
							"v1": 13.0,
							"v2": 0.0,
							"cost": {
								"magic_stone": 2
							}
						},
						{
							"v1": 15.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 3,
								"magic_stone": 3,
								"magic_cloud": 1
							}
						}
					]
				},
				{
					"name": "Dégâts par cible",
					"type": "degats_abs",
					"levels": [
						{
							"v1": 3000.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 3500.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 1
							}
						},
						{
							"v1": 4200.0,
							"v2": 0.0,
							"cost": {
								"magic_stone": 1
							}
						},
						{
							"v1": 5200.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 2
							}
						},
						{
							"v1": 7000.0,
							"v2": 0.0,
							"cost": {
								"magic_stone": 2
							}
						},
						{
							"v1": 10000.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 3,
								"magic_stone": 3,
								"magic_cloud": 1
							}
						}
					]
				},
				{
					"name": "Toucher divin (bonus de dégâts)",
					"type": "boost_%",
					"levels": [
						{
							"v1": 0.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 0.15,
							"v2": 0.0,
							"cost": {
								"magic_wood": 1
							}
						},
						{
							"v1": 0.3,
							"v2": 0.0,
							"cost": {
								"magic_stone": 1
							}
						},
						{
							"v1": 0.5,
							"v2": 0.0,
							"cost": {
								"magic_wood": 2
							}
						},
						{
							"v1": 0.7,
							"v2": 0.0,
							"cost": {
								"magic_stone": 2
							}
						},
						{
							"v1": 1.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 3,
								"magic_stone": 3,
								"magic_cloud": 1
							}
						}
					]
				},
				{
					"name": "Durée du toucher divin",
					"type": "duree_s",
					"levels": [
						{
							"v1": 2.0,
							"v2": 0.0,
							"cost": {}
						},
						{
							"v1": 3.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 1
							}
						},
						{
							"v1": 4.5,
							"v2": 0.0,
							"cost": {
								"magic_stone": 1
							}
						},
						{
							"v1": 6.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 2
							}
						},
						{
							"v1": 8.0,
							"v2": 0.0,
							"cost": {
								"magic_stone": 2
							}
						},
						{
							"v1": 10.0,
							"v2": 0.0,
							"cost": {
								"magic_wood": 3,
								"magic_stone": 3,
								"magic_cloud": 1
							}
						}
					]
				}
			]
		}
	},
	"enemies": {
		"hp_growth": 0.03,
		"boss_hp": 14.0,
		"boss_speed": 0.675,
		"boss_damage": 3.0,
		"archer_hp": 0.6,
		"angel_hp": 4.0,
		"titan_hp": 30000.0,
		"colossus_hp": 45000.0,
		"boss_coop": 1.6,
		"hp_anchors": [
			[1, 40.0],
			[5, 105.0],
			[10, 186.0],
			[13, 300.0],
			[21, 2000.0],
			[28, 7545.0],
			[30, 10000.0],
			[38, 20000.0]
		],
		"guards": [
			{
				"level": 4,
				"hp": 90.0,
				"speed": 2.6
			},
			{
				"level": 12,
				"hp": 220.0,
				"speed": 3.2
			},
			{
				"level": 20,
				"hp": 330.0,
				"speed": 3.4
			}
		]
	},
	"waves": {
		"start_time": 180.0,
		"zone2_time": 180.0,
		"boss_travel_time": 180.0,
		"zone4_time": 180.0,
		"sky_time": 180.0,
		"carry_ratio": 0.5,
		"out_wait_base": 5.0,
		"out_wait_step": 2.0,
		"breaks": [60.0, 60.0, 80.0, 80.0, 100.0, 100.0, 120.0, 120.0, 120.0],
		"spawn": {
			"first_delay": 1.5,
			"interval_first": 1.5,
			"interval_last": 1.125,
			"difficulty_max": 25.0,
			"alive_first": 13.0,
			"alive_last": 18.0,
			"boss_every": 5.0
		},
		"spheres": [
			{
				"difficulty": 1.0,
				"level_first": 1.3,
				"level_step": 1.3,
				"count_base": 3.0,
				"count_step": 2.0,
				"count_mult": 1.0,
				"archers_base": 0.0,
				"archers_step": 0.0,
				"angels_base": 0.0,
				"angels_step": 0.0,
				"angels_max": 0.0
			},
			{
				"difficulty": 8.0,
				"level_first": 12.0,
				"level_step": 1.0,
				"count_base": 5.0,
				"count_step": 3.0,
				"count_mult": 0.5333,
				"archers_base": 1.0,
				"archers_step": 0.5,
				"angels_base": 0.0,
				"angels_step": 0.0,
				"angels_max": 0.0
			},
			{
				"difficulty": 13.0,
				"level_first": 21.0,
				"level_step": 1.0,
				"count_base": 5.0,
				"count_step": 3.0,
				"count_mult": 0.5333,
				"archers_base": 2.0,
				"archers_step": 0.6,
				"angels_base": 0.0,
				"angels_step": 0.0,
				"angels_max": 0.0
			},
			{
				"difficulty": 16.0,
				"level_first": 29.0,
				"level_step": 1.0,
				"count_base": 5.0,
				"count_step": 3.0,
				"count_mult": 0.4333,
				"archers_base": 3.0,
				"archers_step": 0.7,
				"angels_base": 2.0,
				"angels_step": 0.5,
				"angels_max": 7.0
			}
		],
		"endless": {
			"start_level": 36.0,
			"level_every": 12.0,
			"interval_start": 1.5,
			"interval_min": 1.0,
			"interval_time": 600.0,
			"alive_start": 13.0,
			"alive_every": 30.0,
			"alive_max": 22.0,
			"boss_first": 50.0,
			"boss_start": 60.0,
			"boss_min": 25.0,
			"boss_every": 30.0,
			"archers": 0.2,
			"angels": 0.1,
			"angels_max": 6.0
		}
	},
	"zones": {
		"harvest": [
			{
				"wood": 0.0,
				"stone": 0.0
			},
			{
				"wood": 0.5,
				"stone": 0.0
			},
			{
				"wood": 1.0,
				"stone": 0.5
			}
		],
		"clouds": {
			"ground": 45.0,
			"air": 25.0,
			"magic": 0.06,
			"super": 0.01,
			"wood_chance": 0.65,
			"wood_min": 1.0,
			"wood_max": 4.0,
			"stone_min": 1.0,
			"stone_max": 2.0,
			"yield": 10.0
		}
	}
}
