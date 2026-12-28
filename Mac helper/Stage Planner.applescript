-- StageMotif: opens a double-clicked dance file (.stageplan) in the app (the file is still called Choreography App.html), in Safari.
-- install.sh fills in where the app is and builds this into ~/Applications/StageMotif.app.
property appFolder : "__APP_FOLDER__"

on run
	do shell script "open -a Safari " & quoted form of (appFolder & "Choreography App.html")
end run

on open theFiles
	repeat with f in theFiles
		-- hand the dance to the app as a small script beside it; the app opens it when started with ?incoming=
		set incoming to appFolder & "incoming-dance.js"
		do shell script "{ printf 'window.INCOMING_DANCE = '; cat " & quoted form of (POSIX path of f) & "; printf ';'; } > " & quoted form of incoming
		set stamp to do shell script "date +%s"
		do shell script "open -a Safari " & quoted form of ("file://" & my spaces(appFolder & "Choreography App.html") & "?incoming=incoming-dance.js&t=" & stamp)
	end repeat
end open

on spaces(t)
	set AppleScript's text item delimiters to " "
	set parts to text items of t
	set AppleScript's text item delimiters to "%20"
	set t to parts as text
	set AppleScript's text item delimiters to ""
	return t
end spaces
