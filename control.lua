-- Local Power Bar 0.1.7 | Lesestart
-- Die Ereignisse ganz unten rufen update auf. Dort führt der Weg über
-- read_grid (Netz wählen) zu measure (Werte berechnen) und zur Anzeige.
-- Die Funktionsdefinitionen hier oben legen fest, was bei einem Aufruf passiert.
-- 
-- N zählt die Segmente pro Balken, H bestimmt ihre Höhe vor der GUI-Skalierung.
-- 24 × 8 ergibt 192 Pixel. Für 48 Segmente bei gleicher Höhe müsste H auf 4 sinken.
-- Die weiße Marke belegt zusätzlich 6 Pixel. Farben verwenden RGB-Werte von 0 bis 1.
local N, H = 24, 8
local colors = {
  green={r=0.25,g=0.91,b=0.13}, yellow={r=1,g=0.78,b=0.04},
  red={r=1,g=0.08,b=0.04}, idle={r=0.45,g=0.45,b=0.45}
}

-- Welches Netz gehört zum gewählten Standort?
-- opts enthält die Einstellungen des Spielers. lpb-remote wechselt zwischen
-- Körperposition und Ansicht. Ein globales Netz der Oberfläche hat Vorrang.
-- Rückgabe für update: Teilnetz und Beschreibung. Ohne Treffer ist der erste Wert nil.
local function read_grid(player, opts)
  local surface, pos = player.physical_surface, player.physical_position
  if opts["lpb-remote"].value then surface,pos=player.surface,player.position end
  local sub = surface.global_electric_network
  local source = "global"
  if not sub then
    local x,y=pos.x,pos.y
    local poles=surface.find_entities_filtered{
      area={{x-64,y-64},{x+64,y+64}},type="electric-pole",force=player.force
    }

    -- math.huge ist größer als jede endliche Entfernung. So kann der erste
    -- passende Mast den Vergleich gewinnen. Wir suchen nur im Quadrat von ±64 Feldern.
    local best, id=math.huge,math.huge
    for _,pole in pairs(poles) do
      local dx,dy=pole.position.x-x,pole.position.y-y

      -- Zwei verschiedene Prüfungen: max(|dx|, |dy|) testet die quadratische
      -- Versorgungsfläche. dx² + dy² vergleicht danach die Entfernungen ohne Wurzel.
      -- Bei Gleichstand entscheidet die kleinere Mastnummer.
      local dist=dx*dx+dy*dy
      local radius=pole.prototype.get_supply_area_distance(pole.quality) or 0
      if math.max(math.abs(dx),math.abs(dy))<=radius and
         (dist<best or (dist==best and pole.unit_number<id)) and pole.electric_network then
        sub,best,id=pole.electric_network,dist,pole.unit_number
        source="Mast #"..id
      end
    end
  end
  if not sub or not sub.valid then return nil,surface.name end
  return sub,surface.name.." / "..source.." / Teilnetz "..sub.id
end

-- Wie werden aus den Netzdaten sichtbare Segmente?
-- f enthält die Werte des letzten Netzupdates. a ist das Angebot, b der Bedarf.
-- Beide verwenden dieselbe Skala. Der größere Wert füllt die gesamte Höhe aus.
-- Bei 100 MW Angebot und 200 MW Bedarf leuchten 12 der 24 Segmente gelb.
-- Bei 200 MW Angebot und 100 MW Bedarf leuchten alle grün, die Marke steht mittig.
-- Zurück an update gehen a, b, Segmentzahl, Höhe der Marke ab unten und Farbe.
local function measure(f)
  -- Joule je Tick. Speicherladung und -entladung bleiben außen vor.
  local a=f.solar_output+f.primary_output+f.secondary_output
  local b=f.primary_demand+f.secondary_demand
  local scale=math.max(a,b)

  -- Sind beide Werte null, beendet return die Funktion vor der Division durch null.
  -- Bei Gleichstand über null gilt Gelb. Genau 25 % sind noch gelb, darunter gilt Rot.
  -- floor(x + 0.5) rundet eine positive Segmentzahl auf die nächste ganze Zahl.
  if scale==0 then return a,b,0,0,"idle" end
  local color=a>b and "green" or (a<b*0.25 and "red" or "yellow")
  return a,b,math.floor(N*a/scale+0.5),N*H*b/scale,color
end

-- Übergibt dem übergeordneten GUI-Element (parent) ein einzelnes Segment.
-- Der Aufrufer erhält das Element zurück, damit er Farbe und Füllung ändern kann.
-- ignored_by_interaction lässt Mausklicks durch die Anzeige hindurch.
local function bar(parent,name,width,height)
  local e=parent.add{type="progressbar",name=name,value=1,ignored_by_interaction=true}
  e.style.width=width
  e.style.height=height
  e.style.bar_width=height-2
  return e
end

-- Entfernt die vier einzeln gespeicherten Anzeigen früherer Versionen.
-- So bleibt beim Laden alter Spielstände keine zweite Leiste stehen.
local function clean_old(screen)
  for _,name in ipairs({"lpb_background","lpb_stack","lpb_line","lpb_battery"}) do
    if screen[name] then screen[name].destroy() end
  end
end

-- Blendet das aktuelle Panel aus, damit update es später wiederverwenden kann.
-- Fehlt das Panel, prüfen wir noch auf Überreste älterer Versionen.
local function hide(screen)
  if screen.lpb_panel then
    if screen.lpb_panel.visible then screen.lpb_panel.visible=false end
  else
    clean_old(screen)
  end
end

local white={r=1,g=1,b=1}
local blue={r=0.08,g=0.55,b=1}

-- Originale 22x22-PNGs. Leere Zellen halten die Spalten ausgerichtet.

-- make_panel ruft diese Funktion zweimal auf, für oben und für unten.
-- at ist die gerade gebaute Zeile, icons und bpos sind die gewünschten Positionen.
-- Gehört keines der Symbole hierher, spart das frühe return die ganze Zeile.
local function icon_row(parent,at,icons,bpos)
  if icons~=at and bpos~=at then return end
  local grid=parent.add{type="table",name="lpb_"..at,column_count=2,ignored_by_interaction=true}
  grid.style.horizontal_spacing=2
  grid.style.vertical_spacing=0

  -- Eine Tabellenzelle zeigt das in data.lua registrierte Sprite. Ohne Pfad
  -- bleibt der Platz frei. So bleibt die Batterie auch allein in der rechten Spalte.
  -- Beim Blitz ergeben 22 Pixel plus zweimal 3 Pixel Rand die 28 Pixel der Stromspalte.
  local function cell(name,path,margin)
    local e=grid.add{type=path and "sprite" or "empty-widget",name=name,
      sprite=path,ignored_by_interaction=true}
    e.style.width=22
    e.style.height=22
    e.style.left_margin=margin
    e.style.right_margin=margin
  end
  cell("bolt",icons==at and "lpb-blitz" or nil,3)
  if bpos~="off" then
    cell("battery_icon",bpos==at and "lpb-battery" or nil,0)
  end
end

-- Wie entsteht die Leiste? Diese Funktion erstellt die GUI einmal pro Aufbau.
-- kind wählt Rahmen oder transparenten Flow. Der vertikale Inhalt ordnet
-- obere Symbolzeile, Balken und untere Symbolzeile untereinander an.
-- Der horizontale Flow bars stellt Strom und Akku nebeneinander.
local function make_panel(screen,kind,icons,bpos)
  clean_old(screen)
  local panel=screen.add{type=kind,name="lpb_panel",direction="vertical",ignored_by_interaction=true}
  panel.style.padding=4
  local body=panel.add{type="flow",direction="vertical",name="lpb_body",ignored_by_interaction=true}
  body.style.vertical_spacing=0
  icon_row(body,"top",icons,bpos)
  local bars=body.add{type="flow",direction="horizontal",name="bars",ignored_by_interaction=true}
  bars.style.horizontal_spacing=2

  -- Erzeugt eine senkrechte Spalte innerhalb von bars. Der Abstand null
  -- verhindert, dass sich bei 24 Segmenten zusätzliche Lücken aufsummieren.
  local function column(name,width)
    local col=bars.add{type="flow",direction="vertical",name=name,ignored_by_interaction=true}
    col.style.vertical_spacing=0
    col.style.horizontal_align="center"
    col.style.width=width
    return col
  end

  -- Eine von N + 1 Zeilen wird später zur weißen Marke. Damit bleiben immer
  -- N Zeilen für die Erzeugung. Beim Akku liegt Zelle 1 unten, weil wir rückwärts
  -- zählen. Je 3 Pixel Rand gleichen die 6 Pixel der weißen Marke aus.
  local power=column("power",28)
  for i=1,N+1 do bar(power,"row"..i,16,H) end
  local accu=column("accu",bpos=="off" and 4 or 22)
  for i=N,1,-1 do
    local cell=bar(accu,"cell"..i,4,H)
    cell.style.color=blue
    if i==N then cell.style.top_margin=3 end
    if i==1 then cell.style.bottom_margin=3 end
  end
  icon_row(body,"bottom",icons,bpos)
  panel.tags={layout=8,icons=icons,bpos=bpos}
  return panel
end

-- Hier laufen Messung und Anzeige für genau einen Spieler p zusammen.
-- report ist bei /netztest wahr. Dann liefert die Mod auch bei ausgeschalteter
-- Anzeige Messwerte im Chat. Beim normalen Aufruf spart sie sich die Netzsuche,
-- wenn der Spieler die Anzeige deaktiviert hat.
local function update(p,report)
  local opts=settings.get_player_settings(p)
  local screen=p.gui.screen
  local enabled=opts["lpb-enabled"].value
  if not enabled then
    hide(screen)
    if not report then return end
  end
  local sub,desc=read_grid(p,opts)
  if not sub then
    hide(screen)
    if report then p.print(desc.." / kein Netz am Standort") end
    return
  end

  -- Der Mast liefert ein Teilnetz. parent_network liefert das verbundene Gesamtnetz.
  -- Lua verteilt die fünf Rückgabewerte von measure in derselben Reihenfolge
  -- auf die Variablen. fill steuert die Füllung, line die Marke und c die Farbe.
  local f=sub.parent_network.flow_last_tick
  local a,b,fill,line,c=measure(f)

  -- Nur bei positiver Kapazität teilen wir Energie durch Kapazität.
  -- min und max begrenzen den Anteil auf 0 bis 1. 82 % ergeben 20 blaue Segmente.
  -- Für die Chatmeldung gilt: Joule pro Tick × 60 / 1 000 000 ergibt MW.
  local has=f.accumulator_capacity>0
  local ratio=has and math.max(0,math.min(1,f.accumulator_energy/f.accumulator_capacity)) or 0
  local cells=math.floor(ratio*N+0.5)
  if report then
    local charge=has and string.format(" / Akku %.1f%%",100*ratio) or " / keine Akkus"
    p.print(string.format("%s / Angebot %.3f MW / Bedarf %.3f MW / Bilanz %+.3f MW (ohne Akkus)",
      desc,a*0.00006,b*0.00006,(a-b)*0.00006)..charge)
  end
  if not enabled then return end

  -- Die Einstellung "same" übernimmt die Blitzposition. Ohne Akku entfällt sein Symbol.
  -- Die gespeicherten tags merken sich den Aufbau. Ändert sich die Struktur, wird
  -- das Panel neu gebaut. Bei Änderungen an make_panel die Layoutnummer an allen
  -- drei Stellen gemeinsam erhöhen, damit alte Spielstände die neue GUI erhalten.
  local kind=opts["lpb-background"].value and "frame" or "flow"
  local icons=opts["lpb-icons"].value
  local bpos=opts["lpb-battery-position"].value
  if bpos=="same" then bpos=icons end
  if not has then bpos="off" end
  local panel=screen.lpb_panel
  if panel and (panel.tags.layout~=8 or panel.type~=kind or panel.tags.bpos~=bpos or panel.tags.icons~=icons or not panel.lpb_body or not panel.lpb_body.bars) then
    panel.destroy()
    panel=nil
  end
  if not panel then panel=make_panel(screen,kind,icons,bpos) end
  if not panel.visible then panel.visible=true end
  local bars=panel.lpb_body.bars

  -- Die Messung zählt von unten, die GUI von oben. Deshalb kehrt 1 + N minus
  -- Segmentzahl die Richtung um. Bei halbem Bedarf liegt die Marke in Zeile 13.
  local marker=1+N-math.floor(line/H+0.5)
  local s=p.display_scale
  local res=p.display_resolution

  -- Die Fernansicht verschiebt die Leiste um 12 skalierte Pixel nach links.
  -- Das ist unabhängig von der Position, die read_grid für die Messung verwendet.
  -- x wird vom rechten Rand aus berechnet, y vom oberen. Jede Symbolzeile braucht 22 Pixel.
  local offset=p.controller_type==defines.controllers.remote and 12 or 0
  local extra=((icons=="top" or bpos=="top") and 22 or 0) + ((icons=="bottom" or bpos=="bottom") and 22 or 0)
  local x=math.max(4*s, res.width-(math.max((has and bpos~="off") and 32 or 10,opts["lpb-right"].value+offset)+28)*s)
  local y=math.max(4*s,math.min(opts["lpb-top"].value*s,res.height-(N*H+10+extra)*s))
  x,y=math.floor(x),math.floor(y)

  -- key fasst die sichtbaren Werte zusammen. Gleicher Schlüssel bedeutet:
  -- Die Messung ist bereits erfolgt, aber die GUI muss nicht neu gezeichnet werden.
  -- Der Wert -1 unterscheidet einen fehlenden Akku von einem leeren Akku (0).
  local key=table.concat({x,y,s,fill,marker,c,has and cells or -1},"/")
  if report then
    p.print("LPB 0.1.7 / Blitz: "..icons.." / Batterie: "..bpos.." / [img=lpb-blitz] [img=lpb-battery]")
  end
  if panel.tags.state==key then return end
  panel.location={x-math.floor(4*s),y-math.floor(4*s)}
  bars.accu.visible=has

  -- Die Marke bleibt weiß. i zählt die übrigen Segmente von unten ab 1.
  -- Unterhalb der Marke korrigiert +1 die zusätzliche Zeile. Selbst bei null
  -- Erzeugung und positivem Bedarf bleibt unten ein rotes Warnsegment sichtbar.
  for row=1,N+1 do
    local e=bars.power["row"..row]
    local ismark=row==marker
    e.style.width=ismark and 28 or 16
    e.style.height=ismark and 6 or H
    e.style.bar_width=ismark and 4 or H-2
    e.style.color=ismark and white or colors[c]
    local i=N+1-row+(row>marker and 1 or 0)
    e.value=(ismark or i<=fill or (i==1 and c=="red")) and 1 or 0
  end
  if has then
    for i=1,N do bars.accu["cell"..i].value=i<=cells and 1 or 0 end
  end
  panel.tags={layout=8,state=key,icons=icons,bpos=bpos}
end

-- Regelmäßiger Einstieg: 1 Spielsekunde entspricht 60 Ticks.
-- Die Startup-Einstellung bestimmt das Intervall für alle verbundenen Spieler.
-- Erst beim Auslösen ruft Factorio die hier übergebene Funktion auf.
script.on_nth_tick(60*settings.startup["lpb-interval"].value,function()
  for _,p in pairs(game.connected_players) do update(p,false) end
end)

-- Ändert ein Spieler eine laufende Mod-Einstellung mit dem Präfix lpb-,
-- aktualisieren wir seine Anzeige sofort, noch vor dem nächsten Intervall.
script.on_event(defines.events.on_runtime_mod_setting_changed,function(ev)
  if ev.player_index and ev.setting:sub(1,4)=="lpb-" then
    local p=game.get_player(ev.player_index)
    if p then update(p,false) end
  end
end)

-- Der Chatbefehl /netztest ruft dieselbe Funktion mit report=true auf.
-- So stammen die Diagnosewerte aus derselben Rechnung wie die Balken.
commands.add_command("netztest","Lokales Stromnetz und Leistungsbilanz anzeigen",function(ev)
  if ev.player_index then update(game.get_player(ev.player_index),true) end
end)
