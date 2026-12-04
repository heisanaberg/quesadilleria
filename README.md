# Quesadillería

Juego 2D estilo *Papa's Gameria* sobre una quesadillería mexicana. Godot 4 (GDScript), pensado para el navegador (export Web/HTML5).

**Estado:** base funcional con placeholders geométricos (sin arte). El arte propio se integrará después.

## Core loop
1. **Comanda** – llegan clientes con barra de paciencia; toma su orden y se genera el ticket.
2. **Comal** – 4 espacios: tortilla → queso → guisado → doblar. Cocción por tiempo: Cruda (<6 s) → En su punto (6–12 s) → Quemada (>12 s).
3. **Salsas** – crema, queso rallado, cebolla/cilantro, salsa verde y roja, **en el orden del ticket**.
4. **Entrega** – compara ticket vs. quesadilla (tortilla, queso, guisado, toppings, orden, cocción, espera) → puntuación 0–100, estrellas, pago y propina.

Atajos: teclas `1`–`4` cambian de estación.

## Estructura
```
project.godot            1280x720, stretch canvas_items, renderer GL Compatibility
export_presets.cfg       preset "Web" → web_shell/game/index.html
scripts/game_manager.gd  Autoload: dinero, reputación, días, cola, recetas, evaluación
scripts/ui/ph.gd         helpers de placeholders (ColorRect + Label)
scripts/stations/*.gd    una escena/script por estación
scenes/                  main.tscn + scenes/stations/*.tscn
web_shell/               index.html + style.css que alojan el export
tests/smoke_test.gd      prueba headless de la lógica
```

## Ejecutar
```bash
godot --path .                                              # abrir/jugar
godot --headless --path . --script res://tests/smoke_test.gd  # pruebas
```

## Exportar a la web
1. En Godot: *Editor → Administrar plantillas de exportación → Descargar e instalar* (una sola vez).
2. `godot --headless --path . --export-release Web web_shell/game/index.html`
3. Servir `web_shell/` (`python3 -m http.server -d web_shell 8000`) y abrir <http://localhost:8000>.

El export usa `thread_support=false`, así que funciona sin cabeceras COOP/COEP (compatible con `iframe` y GitHub Pages).
