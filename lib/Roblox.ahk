/***********************************************************
* @description: Functions for automating the Roblox window
* @author SP
***********************************************************/

; Updates global variables windowX, windowY, windowWidth, windowHeight
; Optionally takes a known window handle to skip GetRobloxHWND call
; Returns: 1 = successful; 0 = TargetError
GetRobloxClientPos(hwnd?)
{
    global windowX, windowY, windowWidth, windowHeight
    if !IsSet(hwnd)
        hwnd := GetRobloxHWND()

    try
        WinGetClientPos &windowX, &windowY, &windowWidth, &windowHeight, "ahk_id " hwnd
    catch TargetError
        return windowX := windowY := windowWidth := windowHeight := 0
    else
        return 1
}

; Returns: hWnd = successful; 0 = window not found
GetRobloxHWND()
{
	if (hwnd := WinExist("ahk_exe RobloxPlayerBeta.exe"))
		return hwnd
	else if (WinExist("Roblox ahk_exe ApplicationFrameHost.exe"))
    {
        try
            hwnd := ControlGetHwnd("ApplicationFrameInputSinkWindow1")
        catch TargetError
		    hwnd := 0
        return hwnd
    }
	else
		return 0
}

; Finds the y-offset of GUI elements in the current Roblox window
; Image is specific to BSS but can be altered for use in other games
; Optionally takes a known window handle to skip GetRobloxHWND call
; Returns: offset (integer), defaults to 0 on fail (ByRef param fail is then set to 1, else 0)
GetYOffset(hwnd?, &fail?)
{
	static hRoblox := 0, offset := 0
    if !IsSet(hwnd)
        hwnd := GetRobloxHWND()

	if (hwnd = hRoblox)
	{
		fail := 0
		return offset
	}
	else if WinExist("ahk_id " hwnd)
	{
		try WinActivate "ahk_id " hwnd
		GetRobloxClientPos(hwnd)
		pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2 "|" windowY "|60|100")

		Loop 20 ; for red vignette effect
		{
			if ((Gdip_ImageSearch(pBMScreen, bitmaps["toppollen"], &pos, , , , , 20) = 1)
				&& (Gdip_ImageSearch(pBMScreen, bitmaps["toppollenfill"], , x := SubStr(pos, 1, (comma := InStr(pos, ",")) - 1), y := SubStr(pos, comma + 1), x + 41, y + 10, 20) = 0))
			{
				Gdip_DisposeImage(pBMScreen)
				hRoblox := hwnd, fail := 0
				return offset := y - 14
			}
			else if ((y := FindPollenLabel(pBMScreen)) >= 0) ; fallback for see-through top bars
			{
				Gdip_DisposeImage(pBMScreen)
				hRoblox := hwnd, fail := 0
				return offset := y - 14
			}
			else
			{
				if (A_Index = 20)
				{
					Gdip_DisposeImage(pBMScreen), fail := 1
					return 0 ; default offset, change this if needed
				}
				else
				{
					Sleep 50
					Gdip_DisposeImage(pBMScreen)
					pBMScreen := Gdip_BitmapFromScreen(windowX+windowWidth//2 "|" windowY "|60|100")
				}
			}
		}
	}
	else
		return 0
}

; Finds the dark "Pollen" label letters only (background ignored), because the honey/pollen bars are
; see-through and their colour changes with whatever is behind them, so the full-colour toppollen
; picture stopped matching (GUI offset warning, offset stuck at 0 instead of 21 on this PC).
; Returns the y of the label's top inside pBM, or -1.
FindPollenLabel(pBM)
{
	static needle := 0
	if !needle
		needle := Gdip_BitmapFromBase64("iVBORw0KGgoAAAANSUhEUgAAACkAAAALCAYAAADiBKTLAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsMAAA7DAcdvqGQAAACWSURBVEhLrY5LDoUwDANz/0sXCTXoMZ0EVN7CC4+dT4wY46si4tQT21Xksi9LbdbYrq4np9labjPGdnU+KXBhyS0zbqzjmVmvfNIGftX137AuF/mTHGT+r86Tv540sWjDlTfG/cyzQz+1lq3YMXpj9CbmtydZtmLH6I3Rm5i/fhLl8hg5PVmV00+tByvZ4i6jr3pVP7sHckkVJE38lncAAAAASUVORK5CYII=")
	if (Gdip_ImageSearch(pBM, needle, &list, , , , , 60, 0xFF00FF, , 0) < 1)
		return -1
	for match in StrSplit(list, "`n") ; skip false matches on dark scenery: the bar behind the letters is light
	{
		x := Integer(SubStr(match, 1, InStr(match, ",") - 1)), y := Integer(SubStr(match, InStr(match, ",") + 1))
		if ((x >= 3) && (y >= 3) && (PixelBrightness(pBM, x - 3, y + 5) > 300) && (PixelBrightness(pBM, x + 20, y - 3) > 300))
			return y
	}
	return -1
}
PixelBrightness(pBM, x, y) => (c := Gdip_GetPixel(pBM, x, y), ((c >> 16) & 0xFF) + ((c >> 8) & 0xFF) + (c & 0xFF))

; Returns: 1 = successful; 0 = TargetError
ActivateRoblox()
{
	try
		WinActivate (hwnd := WinExist("ahk_exe RobloxPlayerBeta.exe")) ? "ahk_id " hwnd : "Roblox"
	catch
		return 0
	else
		return 1
}
