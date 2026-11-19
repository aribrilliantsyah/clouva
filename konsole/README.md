Konsole live recolor needs `[KonsoleWindow] EnableSecuritySensitiveDBusAPI=true` in ~/.config/konsolerc
(kmyc switches profile over DBus Session.setProfile; Konsole reads this only at startup).
  kwriteconfig6 --file konsolerc --group KonsoleWindow --key EnableSecuritySensitiveDBusAPI true
