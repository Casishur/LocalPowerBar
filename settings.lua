data:extend({
 -- 1 übernimmt den Messwert direkt. 0.25 übernimmt pro Messung ein Viertel der Differenz.
 {type="double-setting",name="lpb-smooth-alpha",setting_type="runtime-per-user",default_value=1,minimum_value=0.1,maximum_value=1},
 -- Die Einheit ist eine Messung. Bei 1 verschwindet die Anzeige beim ersten fehlenden Netz.
 {type="int-setting",name="lpb-hide-grace",setting_type="runtime-per-user",default_value=1,minimum_value=1,maximum_value=5},
 {type="string-setting",name="lpb-battery-position",setting_type="runtime-per-user",default_value="same",allowed_values={"same","top","bottom","off"}},
 {type="string-setting",name="lpb-icons",setting_type="runtime-per-user",default_value="bottom",allowed_values={"top","bottom","off"}},
 {type="bool-setting",name="lpb-enabled",setting_type="runtime-per-user",default_value=true},
 {type="bool-setting",name="lpb-background",setting_type="runtime-per-user",default_value=true},
 {type="int-setting",name="lpb-interval",setting_type="startup",default_value=1,allowed_values={1,5,10,60}},
 {type="int-setting",name="lpb-right",setting_type="runtime-per-user",default_value=280,minimum_value=0,maximum_value=4000},
 {type="int-setting",name="lpb-top",setting_type="runtime-per-user",default_value=44,minimum_value=0,maximum_value=4000},
 {type="int-setting",name="lpb-right-remote",setting_type="runtime-per-user",default_value=292,minimum_value=0,maximum_value=4000},
 {type="int-setting",name="lpb-top-remote",setting_type="runtime-per-user",default_value=44,minimum_value=0,maximum_value=4000},
 {type="bool-setting",name="lpb-remote",setting_type="runtime-per-user",default_value=false}
})
