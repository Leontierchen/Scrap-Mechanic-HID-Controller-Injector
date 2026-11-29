Localization = {
    supported = { "auto", "de", "en" },

    strings = {
        de = {
            -- Tooltips & Alerts
            tip_input = "Eingabegerät (%s)",
            tip_settings = "Kanal-Einstellungen [%s] (%+.2f)",
            alert_btn_neg = "Button (-) gesetzt: %s -> Jetzt Button (+) wählen!",
            alert_dual_done = "2-Button-Achse fertig: %s / %s",
            alert_chan_active = "Kanal zugewiesen: %s",

            -- UI 1: Input Zuweisung (SelectInput.layout) - Titel unverändert
            ui1_title = "Gerätezuweisung & Achsen/Button auswahl",
            ui1_left_header = "1. Controller wählen",
            ui1_right_header = "2. Live-Kanäle (Achsen & Buttons)",
            ui1_status_fmt = "Controller: %s  |  Kanal: %s",
            ui1_no_channel = "Kein Kanal",
            ui1_no_controller = "Bitte Wählen",
            ui1_no_ctrl_active = "Kein Controller aktiv",
            ui1_no_channels_avail = "Keine Kanäle verfügbar",
            ui1_select_ctrl_first = "<- Links zuerst einen Controller wählen!",
            ui1_mode_single = "Modus: Einzel-Kanal",
            ui1_mode_dual = "Modus: 2-Button-Achse",
            ui1_hint_single = "Rechts eine Achse oder einen Button auswählen",
            ui1_hint_dual_1 = "Schritt 1: Button (-) für negative Richtung wählen",
            ui1_hint_dual_2 = "Schritt 2: Button (+) für positive Richtung wählen",
            ui1_btn_disable = "Deaktivieren (Aus)",
            ui1_btn_refresh = "Aktualisieren",
            ui1_btn_close = "Speichern & Schließen",
            ui1_tag_axis = "[ACHSE]",
            ui1_tag_button = "[BUTTON]",
            ui1_moved = " << BEWEGT",
            ui1_pressed = "GEDRÜCKT",
            ui1_released = "Aus (0)",

            -- UI 2: Einstellungen (Settings.layout) - Titel unverändert
            ui2_title = "Eingang & Ausgang Einstellungen",
            ui2_live_out = "Live-Ausgang: %+.3f",
            ui2_live_on = "Live-Ausgang: EIN (1)",
            ui2_live_off = "Live-Ausgang: AUS (0)",
            ui2_bmode_servo = "Modus: SERVO (Winkel)",
            ui2_bmode_speed = "Modus: GESCHWINDIGKEIT",
            ui2_mode_piston = "Modus: PISTON",
            ui2_mode_logic = "Modus: LOGIC",
            ui2_mode_engine = "Modus: MOTOR",
            ui2_invert_on = "Invertieren: EIN",
            ui2_invert_off = "Invertieren: AUS",
            ui2_mult_lbl = "Ausgangs-Multiplikator: %.1fx",
            ui2_offset_lbl = "Offset: %+.2f  %s",
            ui2_piston_def_lbl = "Ruheposition: %d Blöcke",
            ui2_limit_on = "Endstopp-Begrenzer: EIN",
            ui2_limit_off = "Endstopp-Begrenzer: AUS",
            ui2_limit_na = "Endstopp: Im Servo/Piston aktiv",
            ui2_logic_button = "Typ: BUTTON (Halten = Ein)",
            ui2_logic_switch = "Typ: SWITCH (Klick = Umschalten)",
            ui2_engine_coast_on = "Freilauf: EIN (Ausrollen)",
            ui2_engine_coast_off = "Freilauf: AUS (Motorbremse)",
            ui2_min_angle = "Winkel Min: %d Grad",
            ui2_max_angle = "Winkel Max: %d Grad",
            ui2_min_piston = "Piston Min: %d Blöcke",
            ui2_max_piston = "Piston Max: %d Blöcke",
            ui2_smooth_off = "Smoothing: DIREKT (Aus)",
            ui2_smooth_lin = "Smoothing: LINEAR (Rampe)",
            ui2_smooth_fade = "Smoothing: FADE IN / OUT",
            ui2_smooth_exp = "Smoothing: SANFT (Exponentiell)",
            ui2_smooth_bounce = "Smoothing: BOUNCE IN / OUT",
            ui2_smooth_mult = "Rampen-Geschwindigkeit: %.1fx",
            ui2_coast_mult = "Auslauf-Dämpfung: %.1fx",
            ui2_ret_hold = "Loslassen: POSITION HALTEN (Hold)",
            ui2_ret_center = "Loslassen: AUTO-CENTER (Zurück auf 0)",
            ui2_lang_auto = "Sprache: AUTO (Deutsch)",
            ui2_lang_de = "Sprache: DEUTSCH",
            ui2_lang_en = "Sprache: ENGLISCH",
            ui2_btn_reset = "Standardwerte",
            ui2_btn_save = "Speichern & Schließen"
        },

        en = {
            -- Tooltips & Alerts
            tip_input = "Input device (%s)",
            tip_settings = "Channel Settings [%s] (%+.2f)",
            alert_btn_neg = "Button (-) set: %s -> Now select Button (+)!",
            alert_dual_done = "2-Button axis ready: %s / %s",
            alert_chan_active = "Channel assigned: %s",

            -- UI 1: Input Assignment (SelectInput.layout) - Title unchanged
            ui1_title = "Controllers & Channels Selection",
            ui1_left_header = "1. Select Controller",
            ui1_right_header = "2. Live Channels (Axes & Buttons)",
            ui1_status_fmt = "Controller: %s  |  Channel: %s",
            ui1_no_channel = "No Channel",
            ui1_no_controller = "Please Select",
            ui1_no_ctrl_active = "No active controller",
            ui1_no_channels_avail = "No channels available",
            ui1_select_ctrl_first = "<- Select a controller on the left first!",
            ui1_mode_single = "Mode: Single Channel",
            ui1_mode_dual = "Mode: 2-Button Axis",
            ui1_hint_single = "Select an axis or button on the right",
            ui1_hint_dual_1 = "Step 1: Select Button (-) for negative direction",
            ui1_hint_dual_2 = "Step 2: Select Button (+) for positive direction",
            ui1_btn_disable = "Disable (Off)",
            ui1_btn_refresh = "Refresh",
            ui1_btn_close = "Save & Close",
            ui1_tag_axis = "[AXIS]",
            ui1_tag_button = "[BTN]",
            ui1_moved = " << MOVED",
            ui1_pressed = "PRESSED",
            ui1_released = "Off (0)",

            -- UI 2: Settings (Settings.layout) - Title unchanged
            ui2_title = "Input & Output Settings",
            ui2_live_out = "Live Output: %+.3f",
            ui2_live_on = "Live Output: ON (1)",
            ui2_live_off = "Live Output: OFF (0)",
            ui2_bmode_servo = "Mode: SERVO (Angle)",
            ui2_bmode_speed = "Mode: VELOCITY",
            ui2_mode_piston = "Mode: PISTON",
            ui2_mode_logic = "Mode: LOGIC",
            ui2_mode_engine = "Mode: ENGINE",
            ui2_invert_on = "Invert: ON",
            ui2_invert_off = "Invert: OFF",
            ui2_mult_lbl = "Output Multiplier: %.1fx",
            ui2_offset_lbl = "Offset: %+.2f  %s",
            ui2_piston_def_lbl = "Default Position: %d blocks",
            ui2_limit_on = "Endstop Limiter: ON",
            ui2_limit_off = "Endstop Limiter: OFF",
            ui2_limit_na = "Endstop: Active in Servo/Piston",
            ui2_logic_button = "Type: BUTTON (Hold = On)",
            ui2_logic_switch = "Type: SWITCH (Click = Toggle)",
            ui2_engine_coast_on = "Coasting: ON (Freewheel)",
            ui2_engine_coast_off = "Coasting: OFF (Engine Brake)",
            ui2_min_angle = "Angle Min: %d deg",
            ui2_max_angle = "Angle Max: %d deg",
            ui2_min_piston = "Piston Min: %d blocks",
            ui2_max_piston = "Piston Max: %d blocks",
            ui2_smooth_off = "Smoothing: DIRECT (Off)",
            ui2_smooth_lin = "Smoothing: LINEAR (Ramp)",
            ui2_smooth_fade = "Smoothing: FADE IN / OUT",
            ui2_smooth_exp = "Smoothing: SMOOTH (Exponential)",
            ui2_smooth_bounce = "Smoothing: BOUNCE IN / OUT",
            ui2_smooth_mult = "Ramp Speed: %.1fx",
            ui2_coast_mult = "Coasting Damping: %.1fx",
            ui2_ret_hold = "Release: HOLD POSITION",
            ui2_ret_center = "Release: AUTO-CENTER (Return to 0)",
            ui2_lang_auto = "Language: AUTO (English)",
            ui2_lang_de = "Language: GERMAN",
            ui2_lang_en = "Language: ENGLISH",
            ui2_btn_reset = "Reset Defaults",
            ui2_btn_save = "Save & Close"
        }
    }
}

function Localization.resolveLang(langSetting)
    if langSetting == "de" or langSetting == "en" then
        return langSetting
    end
    local gameLang = sm.gui.getCurrentLanguage and sm.gui.getCurrentLanguage() or "English"
    if gameLang == "German" then
        return "de"
    end
    return "en"
end

function Localization.get(langSetting, key, ...)
    local lang = Localization.resolveLang(langSetting)
    local dict = Localization.strings[lang] or Localization.strings.en
    local template = dict[key] or Localization.strings.en[key] or key
    if select("#", ...) > 0 then
        return string.format(template, ...)
    end
    return template
end