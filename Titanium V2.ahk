
#Requires AutoHotkey v2.0
#SingleInstance Force
#Warn
; DPI AWARENESS - 1920x1080 AT 100% SCALING
; ==========================================

try
{
    DllCall("SetProcessDpiAwarenessContext", "Ptr", -4)
}
catch
{
}

#Include "OCR.ahk"

CoordMode "Mouse", "Screen"
CoordMode "Pixel", "Screen"

; ==========================================
; SETTINGS
; ==========================================

global BuyColour := 0x947A26
global ColourVariation := 35

global Running := false
global Busy := false
global PurchaseCount := 0

global AutoShopEnabled := false
global BankEnabled := false
global BankInterval := 600000
global NextBankTime := 0
global BankDue := false

; ANIMAL TRAINER SETTINGS
global AnimalTrainerEnabled := false
global AnimalTrainerDue := false
global NextAnimalTrainerTime := 0
global AnimalTrainerInterval := 1260000 ; 21 minutes

; FAMILY STAMINA SETTINGS
global FamilyEnabled := false
global NextFamilyTime := 0
global FamilyDue := false
global FamilyMaxStamina := 0
global FamilySecondsPerStamina := 0
global FamilyScrollTicks := 0

global CurrentPhase := "IDLE"

global ShopX := 900
global ShopCoordinates := [386, 482, 579, 676, 775, 876, 972]
global MaximumShopScrolls := 10

global GdipToken := 0
global StartButton := 0
global StopButton := 0
global StartHovered := false
global StopHovered := false

; Initialise GDI+ once before drawing the custom buttons.
InitGdip()


; ==========================================
; TITANIUM GUI
; ==========================================

global MainGui := Gui("+AlwaysOnTop", "Titanium")
MainGui.BackColor := "151923"
MainGui.MarginX := 20
MainGui.MarginY := 18

MainGui.SetFont("s22 Bold c70B5FF", "Segoe UI")
MainGui.AddText("x20 y18 w350 h34 Center", "TITANIUM")

MainGui.SetFont("s9 Bold cAAB8CA", "Segoe UI")
MainGui.AddText("x20 y55 w350 h20 Center", "SHOP + BANK + FAMILY + ANIMAL TRAINER")

MainGui.SetFont("s9 Bold c718096", "Segoe UI")
MainGui.AddText("x20 y94 w350 h18 Center", "MACRO STATUS")

MainGui.SetFont("s14 Bold cAAB8CA", "Segoe UI")
global StatusLabel := MainGui.AddText("x20 y116 w350 h28 Center", "IDLE")

MainGui.SetFont("s9 Bold c718096", "Segoe UI")
MainGui.AddText("x20 y157 w350 h18 Center", "SUCCESSFUL PURCHASES")

MainGui.SetFont("s26 Bold cFFFFFF", "Segoe UI")
global CountLabel := MainGui.AddText("x20 y177 w350 h38 Center", "0")

MainGui.SetFont("s9 Bold c65D69B", "Segoe UI")
MainGui.AddText("x20 y224 w350 h22 Center", "GOLD PROTECTION ENABLED")

MainGui.SetFont("s9 cAAB8CA", "Segoe UI")
global CountdownLabel := MainGui.AddText("x20 y257 w350 h20 Center", "Bank cycle: OFF")
global FamilyCountdownLabel := MainGui.AddText("x20 y279 w350 h20 Center", "Family stamina: OFF")
global AnimalTrainerCountdownLabel := MainGui.AddText("x20 y414 w350 h20 Center", "Animal trainer: OFF")

; CYCLE ENABLE CHECKBOXES
MainGui.SetFont("s10 Bold cDCE5F2", "Segoe UI")
global AutoShopCheckbox := MainGui.AddCheckbox("x65 y310 w260 h24 Center", "AUTO SHOP SCANNING")
AutoShopCheckbox.Value := 0
AutoShopCheckbox.OnEvent("Click", ToggleAutoShop)

global BankCheckbox := MainGui.AddCheckbox("x65 y336 w260 h24 Center", "10 MIN BANK DEPOSIT")
BankCheckbox.Value := 0
BankCheckbox.OnEvent("Click", ToggleBankCycle)

global FamilyCheckbox := MainGui.AddCheckbox("x65 y362 w260 h24 Center", "AUTO FAMILY STAMINA")
FamilyCheckbox.Value := 0
FamilyCheckbox.OnEvent("Click", ToggleFamilyCycle)

global AnimalTrainerCheckbox := MainGui.AddCheckbox("x65 y388 w260 h24 Center", "ANIMAL TRAINER")
AnimalTrainerCheckbox.Value := 0
AnimalTrainerCheckbox.OnEvent("Click", ToggleAnimalTrainer)

; FAMILY STAMINA CONFIGURATION
MainGui.SetFont("s9 Bold cAAB8CA", "Segoe UI")
MainGui.AddText("x25 y456 w160 h20", "MAXIMUM STAMINA")
MainGui.AddText("x205 y456 w160 h20", "SECONDS PER STAMINA")
MainGui.SetFont("s10 c151923", "Segoe UI")
global MaxStaminaEdit := MainGui.AddEdit("x25 y479 w155 h27 Number", "100")
global RefillSecondsEdit := MainGui.AddEdit("x205 y479 w160 h27 Number", "300")

MainGui.SetFont("s9 Bold cAAB8CA", "Segoe UI")
MainGui.AddText("x25 y520 w340 h20", "FAMILY PERK TO UPGRADE")
MainGui.SetFont("s10 c151923", "Segoe UI")
global FamilyPerkDropdown := MainGui.AddDropDownList("x25 y543 w340 Choose1", [
    "Enforcers", "Guardians", "Hustlers", "Medics", "Runners",
    "Bagmen", "Insurance", "Veterans", "Demolition", "Boss Hunters"
])

; Optional custom donation amount. Blank keeps the original MAX-button behaviour.
MainGui.SetFont("s9 Bold cAAB8CA", "Segoe UI")
MainGui.AddText("x25 y574 w340 h20", "CUSTOM DONATION AMOUNT (BLANK = MAX)")
MainGui.SetFont("s10 c151923", "Segoe UI")
global CustomDonationEdit := MainGui.AddEdit("x25 y597 w340 h27 Number", "")

; START / STOP BUTTONS
global StartButton := MainGui.AddButton("x85 y638 w100 h40 +0xB", "START")
global StopButton := MainGui.AddButton("x205 y638 w100 h40 +0xB", "STOP")

StartButton.OnEvent("Click", StartMacro)
StopButton.OnEvent("Click", StopMacro)

MainGui.SetFont("s8 Bold c718096", "Segoe UI")
MainGui.AddText("x20 y691 w350 h18 Center", "F12  |  EMERGENCY STOP")

MainGui.SetFont("s7 c718096", "Segoe UI")
MainGui.AddText("x20 y720 w350 h14 Center", "MADE BY ALI")

MainGui.OnEvent("Close", GuiClose)

OnMessage(0x002B, DrawOwnerButton)
OnMessage(0x0200, ButtonMouseMove)
OnMessage(0x02A3, ButtonMouseLeave)

MainGui.Show("w390 h756")
RedrawButtons()

Hotkey("F12", (*) => StopMacro())

; ==========================================
; GDI+ INITIALISATION
; ==========================================

InitGdip()
{
    global GdipToken

    startupInput := Buffer(A_PtrSize = 8 ? 24 : 16, 0)
    NumPut("UInt", 1, startupInput, 0)

    result := DllCall(
        "gdiplus\GdiplusStartup",
        "UPtr*", &GdipToken,
        "Ptr", startupInput,
        "Ptr", 0,
        "Int"
    )

    if result != 0
        throw Error("Could not initialise GDI+.")
}

RedrawButtons()
{
    global StartButton, StopButton

    if IsObject(StartButton)
        DllCall("InvalidateRect", "Ptr", StartButton.Hwnd, "Ptr", 0, "Int", true)

    if IsObject(StopButton)
        DllCall("InvalidateRect", "Ptr", StopButton.Hwnd, "Ptr", 0, "Int", true)
}

ButtonMouseMove(wParam, lParam, msg, hwnd)
{
    global StartButton, StopButton
    global StartHovered, StopHovered

    if !IsObject(StartButton) || !IsObject(StopButton)
        return

    if hwnd = StartButton.Hwnd
    {
        if !StartHovered
        {
            StartHovered := true
            StopHovered := false
            TrackButtonLeave(hwnd)
            RedrawButtons()
        }
    }
    else if hwnd = StopButton.Hwnd
    {
        if !StopHovered
        {
            StopHovered := true
            StartHovered := false
            TrackButtonLeave(hwnd)
            RedrawButtons()
        }
    }
}

ButtonMouseLeave(wParam, lParam, msg, hwnd)
{
    global StartButton, StopButton
    global StartHovered, StopHovered

    changed := false

    if IsObject(StartButton) && hwnd = StartButton.Hwnd
    {
        StartHovered := false
        changed := true
    }

    if IsObject(StopButton) && hwnd = StopButton.Hwnd
    {
        StopHovered := false
        changed := true
    }

    if changed
        RedrawButtons()
}

TrackButtonLeave(hwnd)
{
    size := A_PtrSize = 8 ? 24 : 16
    tracking := Buffer(size, 0)

    NumPut("UInt", size, tracking, 0)
    NumPut("UInt", 2, tracking, 4)
    NumPut("Ptr", hwnd, tracking, 8)
    NumPut("UInt", 0, tracking, 8 + A_PtrSize)

    DllCall("TrackMouseEvent", "Ptr", tracking)
}

DrawOwnerButton(wParam, lParam, msg, hwnd)
{
    global StartButton, StopButton
    global StartHovered, StopHovered

    if !lParam
        return

    hwndOffset := A_PtrSize = 8 ? 24 : 20
    hdcOffset := A_PtrSize = 8 ? 32 : 24
    rectOffset := A_PtrSize = 8 ? 40 : 28

    buttonHwnd := NumGet(lParam, hwndOffset, "Ptr")

    if !IsObject(StartButton) || !IsObject(StopButton)
        return

    if buttonHwnd != StartButton.Hwnd && buttonHwnd != StopButton.Hwnd
        return

    hdc := NumGet(lParam, hdcOffset, "Ptr")

    left := NumGet(lParam, rectOffset, "Int")
    top := NumGet(lParam, rectOffset + 4, "Int")
    right := NumGet(lParam, rectOffset + 8, "Int")
    bottom := NumGet(lParam, rectOffset + 12, "Int")

    width := right - left
    height := bottom - top

    isStart := buttonHwnd = StartButton.Hwnd

    if isStart
    {
        baseColour := StartHovered ? 0xFF35AD7B : 0xFF238B62
        shadowColour := 0xFF102B25
    }
    else
    {
        baseColour := StopHovered ? 0xFFE96161 : 0xFFC94343
        shadowColour := 0xFF351B20
    }

    itemState := NumGet(lParam, 16, "UInt")
    pressed := (itemState & 0x0001) != 0

    if pressed
        baseColour := isStart ? 0xFF176B4A : 0xFF9F3030

    graphics := 0
    path := 0
    brush := 0

    if DllCall("gdiplus\GdipCreateFromHDC", "Ptr", hdc, "Ptr*", &graphics, "Int") != 0
        return 1

    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", graphics, "Int", 4)

    path := CreateRoundedPath(left + 1, top + 2, width - 2, height - 3, 10)

    if path
    {
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", shadowColour, "Ptr*", &brush, "Int")

        if brush
        {
            DllCall("gdiplus\GdipFillPath", "Ptr", graphics, "Ptr", brush, "Ptr", path, "Int")
            DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
            brush := 0
        }

        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
        path := 0
    }

    path := CreateRoundedPath(left + 1, top + 1, width - 2, height - 4, 10)

    if path
    {
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", baseColour, "Ptr*", &brush, "Int")

        if brush
        {
            DllCall("gdiplus\GdipFillPath", "Ptr", graphics, "Ptr", brush, "Ptr", path, "Int")
            DllCall("gdiplus\GdipDeleteBrush", "Ptr", brush)
            brush := 0
        }

        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
        path := 0
    }

    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", graphics)

    buttonText := isStart ? "START" : "STOP"
    DrawButtonText(hdc, buttonText, left, top, right, bottom - 2)

    return 1
}

CreateRoundedPath(x, y, w, h, radius)
{
    path := 0

    if DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path, "Int") != 0
        return 0

    d := radius * 2

    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + w - d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90, "Int")
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + w - d, "Float", y + h - d, "Float", d, "Float", d, "Float", 0, "Float", 90, "Int")
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y + h - d, "Float", d, "Float", d, "Float", 90, "Float", 90, "Int")
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90, "Int")

    DllCall("gdiplus\GdipClosePathFigure", "Ptr", path, "Int")

    return path
}

DrawButtonText(hdc, label, left, top, right, bottom)
{
    hFont := DllCall(
        "CreateFontW",
        "Int", -15, "Int", 0, "Int", 0, "Int", 0,
        "Int", 700, "UInt", 0, "UInt", 0, "UInt", 0,
        "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 5,
        "UInt", 0, "Str", "Segoe UI", "Ptr"
    )

    oldFont := DllCall("SelectObject", "Ptr", hdc, "Ptr", hFont, "Ptr")

    DllCall("SetBkMode", "Ptr", hdc, "Int", 1)
    DllCall("SetTextColor", "Ptr", hdc, "UInt", 0xFFFFFF)

    textRect := Buffer(16, 0)

    NumPut("Int", left, textRect, 0)
    NumPut("Int", top, textRect, 4)
    NumPut("Int", right, textRect, 8)
    NumPut("Int", bottom, textRect, 12)

    DllCall("DrawTextW", "Ptr", hdc, "Str", label, "Int", -1, "Ptr", textRect, "UInt", 0x0001 | 0x0004 | 0x0020)

    DllCall("SelectObject", "Ptr", hdc, "Ptr", oldFont)
    DllCall("DeleteObject", "Ptr", hFont)
}

; ==========================================
; STATUS DISPLAY
; ==========================================

UpdateStatusText(message)
{
    global StatusLabel, CurrentPhase

    CurrentPhase := message
    StatusLabel.Text := message

    if message = "IDLE"
        StatusLabel.SetFont("cAAB8CA")
    else if message = "IN CYCLE"
        StatusLabel.SetFont("c65D69B")
    else if message = "BANK CYCLE"
        StatusLabel.SetFont("cFFD166")
    else if message = "FAMILY DONATION"
        StatusLabel.SetFont("c70B5FF")
    else if message = "ANIMAL TRAINER"
        StatusLabel.SetFont("cFFD166")
}

; ==========================================
; BANK COUNTDOWN
; ==========================================

UpdateBankCountdown()
{
    global BankEnabled, BankDue
    global NextBankTime, CountdownLabel

    if !BankEnabled
    {
        CountdownLabel.Text := "Bank cycle: OFF"
        return
    }

    if BankDue || NextBankTime = 0
    {
        CountdownLabel.Text := "Bank cycle: Waiting for first deposit"
        return
    }

    remaining := Max(0, Ceil((NextBankTime - A_TickCount) / 1000))

    minutes := Floor(remaining / 60)
    seconds := Mod(remaining, 60)

    CountdownLabel.Text := Format("Bank cycle: {:02}:{:02}", minutes, seconds)
}

ToggleAutoShop(ctrl, *)
{
    global AutoShopEnabled
    AutoShopEnabled := ctrl.Value
}

ToggleBankCycle(ctrl, *)
{
    global BankEnabled, BankDue, NextBankTime

    BankEnabled := ctrl.Value

    if BankEnabled
    {
        BankDue := true
        NextBankTime := 0
    }
    else
    {
        BankDue := false
        NextBankTime := 0
    }

    UpdateBankCountdown()
}

; ==========================================
; FAMILY STAMINA TIMER AND SETTINGS
; ==========================================

ReadFamilySettings(showError := false)
{
    global MaxStaminaEdit, RefillSecondsEdit
    global FamilyMaxStamina, FamilySecondsPerStamina

    maxText := Trim(MaxStaminaEdit.Value)
    refillText := Trim(RefillSecondsEdit.Value)

    if !RegExMatch(maxText, "^\d+$") || !RegExMatch(refillText, "^\d+$")
    {
        if showError
            MsgBox "Enter a whole-number maximum stamina and seconds-per-stamina value.", "Family stamina settings", "Icon!"
        return false
    }

    maxValue := Integer(maxText)
    refillValue := Integer(refillText)

    if maxValue < 2 || refillValue < 1
    {
        if showError
            MsgBox "Maximum stamina must be at least 2, and refill seconds must be at least 1.", "Family stamina settings", "Icon!"
        return false
    }

    FamilyMaxStamina := maxValue
    FamilySecondsPerStamina := refillValue
    return true
}

FamilyRefillDurationMs()
{
    global FamilyMaxStamina, FamilySecondsPerStamina
    ; Donate at max stamina minus one, starting from zero after the initial donation.
    return (FamilyMaxStamina - 1) * FamilySecondsPerStamina * 1000
}

UpdateFamilyCountdown()
{
    global FamilyEnabled, FamilyDue, NextFamilyTime, FamilyCountdownLabel

    if !FamilyEnabled
    {
        FamilyCountdownLabel.Text := "Family stamina: OFF"
        return
    }

    if FamilyDue || NextFamilyTime = 0
    {
        FamilyCountdownLabel.Text := "Family stamina: Initial donation pending"
        return
    }

    remaining := Max(0, Ceil((NextFamilyTime - A_TickCount) / 1000))
    hours := Floor(remaining / 3600)
    minutes := Floor(Mod(remaining, 3600) / 60)
    seconds := Mod(remaining, 60)
    FamilyCountdownLabel.Text := Format("Family stamina: {:02}:{:02}:{:02}", hours, minutes, seconds)
}

ToggleFamilyCycle(ctrl, *)
{
    global FamilyEnabled, FamilyDue, NextFamilyTime

    FamilyEnabled := ctrl.Value

    if FamilyEnabled
    {
        if !ReadFamilySettings(true)
        {
            FamilyEnabled := false
            ctrl.Value := 0
            UpdateFamilyCountdown()
            return
        }

        ; The first donation is performed once the macro reaches the family step.
        FamilyDue := true
        NextFamilyTime := 0
    }
    else
    {
        FamilyDue := false
        NextFamilyTime := 0
    }

    UpdateFamilyCountdown()
}

; ==========================================
; ANIMAL TRAINER TIMER
; ==========================================

ToggleAnimalTrainer(ctrl, *)
{
    global AnimalTrainerEnabled, AnimalTrainerDue, NextAnimalTrainerTime

    AnimalTrainerEnabled := ctrl.Value
    if AnimalTrainerEnabled
    {
        AnimalTrainerDue := true
        NextAnimalTrainerTime := 0
    }
    else
    {
        AnimalTrainerDue := false
        NextAnimalTrainerTime := 0
    }

    UpdateAnimalTrainerCountdown()
}

UpdateAnimalTrainerCountdown()
{
    global AnimalTrainerEnabled, AnimalTrainerDue, NextAnimalTrainerTime
    global AnimalTrainerCountdownLabel

    if !AnimalTrainerEnabled
    {
        AnimalTrainerCountdownLabel.Text := "Animal trainer: OFF"
        return
    }

    if AnimalTrainerDue || NextAnimalTrainerTime = 0
    {
        AnimalTrainerCountdownLabel.Text := "Animal trainer: First cycle pending"
        return
    }

    remaining := Max(0, Ceil((NextAnimalTrainerTime - A_TickCount) / 1000))
    minutes := Floor(remaining / 60)
    seconds := Mod(remaining, 60)
    AnimalTrainerCountdownLabel.Text := Format("Animal trainer: {:02}:{:02}", minutes, seconds)
}

; ==========================================
; START / STOP
; ==========================================

StartMacro(*)
{
    global Running, AutoShopEnabled, BankEnabled, BankDue, NextBankTime
    global FamilyEnabled, FamilyDue, NextFamilyTime
    global AnimalTrainerEnabled, AnimalTrainerDue, NextAnimalTrainerTime

    if Running
        return

    if !AutoShopEnabled && !BankEnabled && !FamilyEnabled && !AnimalTrainerEnabled
    {
        MsgBox "Select at least one option: Auto Shop Scanning, Bank Deposit, Family Stamina, or Animal Trainer.", "TITANIUM", "Icon!"
        return
    }

    if FamilyEnabled && !ReadFamilySettings(true)
        return

    Running := true

    BankDue := BankEnabled
    NextBankTime := 0

    ; Family donation is due immediately,
    ; but will happen AFTER the first shop scan
    ; and AFTER the bank deposit if it is enabled.
    FamilyDue := FamilyEnabled
    NextFamilyTime := 0

    AnimalTrainerDue := AnimalTrainerEnabled
    NextAnimalTrainerTime := 0

    UpdateBankCountdown()
    UpdateFamilyCountdown()
    UpdateAnimalTrainerCountdown()
    UpdateStatusText("IN CYCLE")

    ; Minimise the always-on-top control panel so it cannot cover the game.
    WinMinimize "ahk_id " MainGui.Hwnd

    SetTimer MacroCycle, -10
}

StopMacro(*)
{
    global Running, MainGui

    Running := false
    SendEvent "{LButton Up}"

    UpdateStatusText("IDLE")
    UpdateBankCountdown()
    UpdateFamilyCountdown()
    UpdateAnimalTrainerCountdown()

    ; Restore the control panel when stopped (including with F12).
    if IsObject(MainGui)
        WinRestore "ahk_id " MainGui.Hwnd
}

GuiClose(*)
{
    StopMacro()
    ExitApp()
}

; ==========================================
; SAFE WAIT
; ==========================================

WaitSafe(milliseconds)
{
    global Running

    remaining := milliseconds
    lastDisplay := -1

    while remaining > 0
    {
        if !Running
            return false

        currentSecond := Floor(A_TickCount / 1000)

        if currentSecond != lastDisplay
        {
            UpdateBankCountdown()
            UpdateFamilyCountdown()
            UpdateAnimalTrainerCountdown()
            lastDisplay := currentSecond
        }

        step := Min(50, remaining)
        Sleep step
        remaining -= step
    }

    UpdateBankCountdown()
    UpdateFamilyCountdown()
    UpdateAnimalTrainerCountdown()
    return Running
}

; ==========================================
; SIDEWAYS MOUSE MOVEMENT
; ==========================================

MoveAcrossButton(x, y)
{
    MouseMove x - 15, y + 3, 8

    if !WaitSafe(150)
        return false

    MouseMove x + 12, y - 3, 8

    if !WaitSafe(150)
        return false

    MouseMove x, y, 5

    return WaitSafe(200)
}

; ==========================================
; GOLD BAR OCR PROTECTION
; ==========================================

IsGoldButton(buttonX, buttonY)
{
    ocrX := buttonX - 130
    ocrY := buttonY - 91

    try
    {
        result := OCR.FromRect(ocrX, ocrY, 260, 85, {lang: "en-US", scale: 5})
        detectedText := result.Text

        if RegExMatch(detectedText, "i)(GOLD|COLD|G0LD)\s*BARS?")
            return true

        result := OCR.FromRect(ocrX, ocrY, 260, 85, {lang: "en-US", scale: 7})
        detectedText := result.Text

        if RegExMatch(detectedText, "i)(GOLD|COLD|G0LD)\s*BARS?")
            return true

        return false
    }
    catch
    {
        return true
    }
}

IsGoldLabelAtPosition(scanX, scanY)
{
    ocrX := scanX - 130
    ocrY := scanY - 35

    try
    {
        result := OCR.FromRect(ocrX, ocrY, 260, 70, {lang: "en-US", scale: 5})
        detectedText := result.Text

        if RegExMatch(detectedText, "i)(GOLD|COLD|G0LD)\s*BARS?")
            return true

        result := OCR.FromRect(ocrX, ocrY, 260, 70, {lang: "en-US", scale: 7})
        detectedText := result.Text

        if RegExMatch(detectedText, "i)(GOLD|COLD|G0LD)\s*BARS?")
            return true

        return false
    }
    catch
    {
        return true
    }
}

; ==========================================
; CHECK AND BUY BUTTON
; ==========================================

HoverAndClick(x, y)
{
    if !MoveAcrossButton(x, y)
        return false

    Click x, y

    return WaitSafe(1500)
}

CheckButton(x, y, protectGold := true)
{
    global BuyColour, ColourVariation
    global Running, PurchaseCount, CountLabel

    if !Running
        return false

    foundX := 0
    foundY := 0

    try
    {
        ; Original search dimensions preserved.
        found := PixelSearch(
            &foundX, &foundY,
            x - 40, y - 20,
            x + 40, y + 20,
            BuyColour, ColourVariation
        )
    }
    catch
    {
        return true
    }

    if !found
        return true

    if protectGold && IsGoldLabelAtPosition(x, y)
        return true

    if protectGold && IsGoldButton(x, y)
        return true

    if !HoverAndClick(x, y)
        return false

    PurchaseCount += 1
    CountLabel.Text := PurchaseCount

    return WaitSafe(100)
}

; ==========================================
; FIRST BUTTON - SPECIAL DOUBLE CLICK
; ==========================================

ClickFirstButton()
{
    global PurchaseCount, CountLabel, ShopX

    if !MoveAcrossButton(ShopX, 386)
        return false

    Click ShopX, 386

    if !WaitSafe(500)
        return false

    if !MoveAcrossButton(ShopX, 386)
        return false

    Click ShopX, 386

    if !WaitSafe(1500)
        return false

    PurchaseCount += 1
    CountLabel.Text := PurchaseCount

    return true
}

CheckFirstButton()
{
    global BuyColour, ColourVariation, Running, ShopX

    if !Running
        return false

    foundX := 0
    foundY := 0

    try
    {
        found := PixelSearch(
            &foundX, &foundY,
            ShopX - 40, 366,
            ShopX + 40, 406,
            BuyColour,
            ColourVariation
        )
    }
    catch
    {
        return true
    }

    if !found
        return true

    if IsGoldLabelAtPosition(ShopX, 386)
        return true

    if IsGoldButton(ShopX, 386)
        return true

    return ClickFirstButton()
}

; ==========================================
; SCAN ALL SEVEN ORIGINAL COORDINATES
; ==========================================

ScanShopCoordinates()
{
    global Running, ShopX, ShopCoordinates

    if !CheckFirstButton()
        return false

    if !WaitSafe(100)
        return false

    Loop ShopCoordinates.Length - 1
    {
        if !Running
            return false

        y := ShopCoordinates[A_Index + 1]

        if !CheckButton(ShopX, y, true)
            return false

        if !WaitSafe(100)
            return false
    }

    ; Occasional extra button position.
    if !CheckButton(900, 1000, true)
        return false

    return Running
}

; ==========================================
; SCROLL DOWN ONE NOTCH
; ==========================================

ScrollDownOneNotch()
{
    global Running, ShopX

    if !Running
        return false

    MouseMove ShopX, 800, 0

    if !WaitSafe(300)
        return false

    SendEvent "{WheelDown}"

    if !WaitSafe(700)
        return false

    ; Check the occasional extra button position.
    if !CheckButton(900, 1000, true)
        return false

    if !WaitSafe(100)
        return false

    if !CheckButton(ShopX, 970, true)
        return false

    return Running
}

; ==========================================
; SCAN ENTIRE SHOP
; ==========================================

ScanEntireShop()
{
    global Running, MaximumShopScrolls

    if !Running
        return false

    if !ScanShopCoordinates()
        return false

    if !WaitSafe(250)
        return false

    Loop MaximumShopScrolls
    {
        if !Running
            return false

        if !ScrollDownOneNotch()
            return false

        if !WaitSafe(150)
            return false
    }

    if !CheckButton(900, 970, true)
        return false

    if !WaitSafe(150)
        return false

    if !CheckButton(905, 970, true)
        return false

    return Running
}

; ==========================================
; SCROLL BACK TO TOP
; ==========================================

ScrollToTop()
{
    global Running, ShopX

    MouseMove ShopX, 800, 0

    Loop 12
    {
        if !WaitSafe(100)
            return false

        SendEvent "{WheelUp 8}"

        if !WaitSafe(500)
            return false
    }

    return WaitSafe(1000)
}

; ==========================================
; FAMILY STAMINA DONATION
; ==========================================

; Every family button uses the same sideways movement
; before clicking, just like the shop buttons.

FamilyClick(x, y)
{
    if !MoveAcrossButton(x, y)
        return false

    Click x, y

    ; One full second after each family/shop button click.
    return WaitSafe(1000)
}

; Family tab can occasionally miss a single click. Move across the
; target first, then double-click it with a short interval between clicks.
FamilyDoubleClick(x, y)
{
    if !MoveAcrossButton(x, y)
        return false

    Click x, y

    if !WaitSafe(350)
        return false

    Click x, y

    return WaitSafe(1000)
}

FamilyPerkDetails()
{
    global FamilyPerkDropdown

    perk := FamilyPerkDropdown.Text
    ; Scroll positions are cumulative from the top of the family perk list.
    perks := Map(
        "Enforcers",   {x: 1744, y: 403, ticks: 0},
        "Guardians",   {x: 1744, y: 545, ticks: 0},
        "Hustlers",    {x: 1744, y: 682, ticks: 0},
        "Medics",      {x: 1744, y: 825, ticks: 0},
        "Runners",     {x: 1744, y: 963, ticks: 0},
        "Bagmen",      {x: 1744, y: 1002, ticks: 1},
        "Insurance",   {x: 1744, y: 943, ticks: 3},
        "Veterans",    {x: 1744, y: 982, ticks: 4},
        "Demolition",  {x: 1744, y: 1023, ticks: 5},
        "Boss Hunters",{x: 1744, y: 1022, ticks: 7}
    )

    if !perks.Has(perk)
        throw Error("Select a valid family perk from the dropdown.")

    return perks[perk]
}

ResetFamilyScrollToTop()
{
    global Running, FamilyScrollTicks

    ; The game preserves the family upgrades scroll position when changing tabs.
    ; Always force the list back to its top before selecting a perk so changing
    ; the dropdown between runs cannot leave the next selection at the wrong row.
    MouseMove 1744, 900, 0

    Loop 8
    {
        if !Running
            return false

        SendEvent "{WheelUp}"
        if !WaitSafe(350)
            return false
    }

    ; Treat the list as being at the top after the reset sequence.
    FamilyScrollTicks := 0
    return Running
}

ScrollFamilyToTicks(targetTicks)
{
    global Running, FamilyScrollTicks

    delta := targetTicks - FamilyScrollTicks
    if delta = 0
        return true

    ; Keep the pointer over the family perk list while scrolling.
    MouseMove 1744, 900, 0

    direction := delta > 0 ? "WheelDown" : "WheelUp"
    step := delta > 0 ? 1 : -1
    Loop Abs(delta)
    {
        if !Running
            return false

        SendEvent "{" direction "}"
        if !WaitSafe(500)
            return false

        FamilyScrollTicks += step
    }

    return FamilyScrollTicks = targetTicks
}

DonateFamilyStamina()
{
    global Running, CustomDonationEdit

    if !Running
        return false

    perk := FamilyPerkDetails()

    ; 1. Open the family tab. Use a side-to-side mouse move followed
    ;    by a double-click to make sure the game registers the tab change.
    if !FamilyDoubleClick(150, 751)
        return false

    ; 2. Open the family upgrade/perk page.
    if !FamilyClick(813, 171)
        return false

    ; 3. Register the upgrades tab with an additional side-to-side mouse move and click.
    if !FamilyClick(1600, 477)
        return false

    ; 4. Reset the family upgrades list to the top before every donation.
    ;    This also handles a different perk being selected between macro runs.
    if !ResetFamilyScrollToTop()
        return false

    ; 5. Scroll down only as far as the selected perk requires.
    if !ScrollFamilyToTicks(perk.ticks)
        return false

    ; 6. Select the requested family perk.
    if !FamilyClick(perk.x, perk.y)
        return false

    ; 7. Use a custom amount when entered in the GUI; otherwise use MAX.
    customAmount := Trim(CustomDonationEdit.Value)

    if customAmount = ""
    {
        if !FamilyClick(1152, 520)
            return false
    }
    else
    {
        if !RegExMatch(customAmount, "^\d+$") || Integer(customAmount) < 1
            throw Error("Custom donation amount must be a whole number greater than zero.")

        ; Focus the in-game amount field using the sideways-movement double-click,
        ; replace its entire contents, then enter the requested amount.
        if !FamilyDoubleClick(894, 528)
            return false

        SendEvent "^a"
        if !WaitSafe(150)
            return false

        SendText customAmount
        if !WaitSafe(500)
            return false
    }

    ; 8. DONATE confirmation button (original coordinate retained).
    if !FamilyClick(812, 661)
        return false

    ; 9. Return to the shop.
    if !FamilyClick(179, 400)
        return false

    ; 10. Click the shop to start its cooldown before rescanning.
    if !FamilyClick(789, 762)
        return false

    return Running
}

; ==========================================
; ANIMAL TRAINER CYCLE
; ==========================================

AnimalTrainerCycle()
{
    global Running

    if !Running
        return false

    ; Each target uses the same sideways mouse movement and double-click
    ; method to help the game reliably register the action.
    if !FamilyDoubleClick(131, 149)
        return false
    if !FamilyDoubleClick(1037, 720)
        return false
    if !FamilyDoubleClick(978, 222)
        return false
    if !FamilyDoubleClick(1165, 760)
        return false
    if !FamilyDoubleClick(447, 222)
        return false
    if !FamilyDoubleClick(453, 891)
        return false
    if !FamilyDoubleClick(1518, 155)
        return false

    ; Close the animal training menu, return to the shop, and register it.
    if !FamilyDoubleClick(146, 400)
        return false
    if !FamilyDoubleClick(727, 553)
        return false

    return Running
}

; ==========================================
; BANK CYCLE
; ==========================================

TabDoubleClick(x, y)
{
    if !MoveAcrossButton(x, y)
        return false

    Click x, y

    if !WaitSafe(300)
        return false

    Click x, y

    return WaitSafe(500)
}

DepositAllClick()
{
    if !MoveAcrossButton(900, 614)
        return false

    Click 900, 614

    if !WaitSafe(300)
        return false

    Click 900, 614

    return WaitSafe(500)
}

DepositMoney()
{
    if !TabDoubleClick(137, 498)
        return false

    if !WaitSafe(2000)
        return false

    if !DepositAllClick()
        return false

    if !WaitSafe(2000)
        return false

    if !TabDoubleClick(146, 397)
        return false

    if !MoveAcrossButton(825, 834)
        return false

    Click 825, 834

    if !WaitSafe(500)
        return false

    if !WaitSafe(5000)
        return false

    return true
}

; ==========================================
; MAIN MACRO CYCLE
; ==========================================

MacroCycle()
{
    global Running, Busy, AutoShopEnabled
    global BankEnabled, BankDue
    global NextBankTime, BankInterval
    global FamilyEnabled, FamilyDue
    global NextFamilyTime
    global AnimalTrainerEnabled, AnimalTrainerDue, NextAnimalTrainerTime, AnimalTrainerInterval

    if !Running || Busy
        return

    Busy := true

    try
    {
        Loop
        {
            if !Running
                break

            ; ======================================
            ; 1. AUTO SHOP SCANNING (OPTIONAL)
            ; ======================================

            UpdateStatusText("IN CYCLE")

            if AutoShopEnabled
            {
                if !ScanEntireShop()
                    break

                if !Running
                    break

                ; Return to the top only when auto shop is enabled.
                if !ScrollToTop()
                    break

                if !WaitSafe(1000)
                    break

                if !Running
                    break
            }

            ; ======================================
            ; 3. BANK DEPOSIT WHEN DUE
            ; ======================================

            if BankEnabled && (BankDue || A_TickCount >= NextBankTime)
            {
                UpdateStatusText("BANK CYCLE")

                if !DepositMoney()
                    break

                ; Schedule next deposit 10 minutes
                ; after the current deposit completes.
                if BankEnabled
                {
                    NextBankTime := A_TickCount + BankInterval
                    BankDue := false
                }

                UpdateStatusText("IN CYCLE")
            }

            if !Running
                break

            ; ======================================
            ; 4. FAMILY STAMINA WHEN DUE
            ; ======================================

            if FamilyEnabled && (FamilyDue || A_TickCount >= NextFamilyTime)
            {
                UpdateStatusText("FAMILY DONATION")

                if !DonateFamilyStamina()
                    break

                ; Start the stamina refill timer only after the initial/current
                ; donation completes. One stamina remains unfilled at the trigger.
                if FamilyEnabled
                {
                    if !ReadFamilySettings(false)
                        throw Error("Family stamina settings became invalid.")

                    NextFamilyTime := A_TickCount + FamilyRefillDurationMs()
                    FamilyDue := false
                    UpdateFamilyCountdown()
                }

                UpdateStatusText("IN CYCLE")
            }

            if !Running
                break

            ; ======================================
            ; 5. ANIMAL TRAINER WHEN DUE (21 MINUTES)
            ; ======================================

            if AnimalTrainerEnabled && (AnimalTrainerDue || A_TickCount >= NextAnimalTrainerTime)
            {
                UpdateStatusText("ANIMAL TRAINER")

                if !AnimalTrainerCycle()
                    break

                ; Begin the 21-minute interval after the first/current cycle finishes.
                if AnimalTrainerEnabled
                {
                    NextAnimalTrainerTime := A_TickCount + AnimalTrainerInterval
                    AnimalTrainerDue := false
                    UpdateAnimalTrainerCountdown()
                }

                UpdateStatusText("IN CYCLE")
            }

            if !Running
                break

            ; ======================================
            ; 6. WAIT BEFORE NEXT SHOP SCAN
            ; ======================================

            if !WaitSafe(5000)
                break
        }
    }
    finally
    {
        Busy := false

        if Running
        {
            UpdateStatusText("IDLE")
            UpdateBankCountdown()
            UpdateFamilyCountdown()
            UpdateAnimalTrainerCountdown()
            SetTimer MacroCycle, -10
        }
    }
}

