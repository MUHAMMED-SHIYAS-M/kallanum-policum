/// Supported UI languages for Kallanum Policum.
enum AppLanguage {
  ml,
  en;

  String get code => name;

  static AppLanguage fromCode(String? value) {
    return value == 'en' ? AppLanguage.en : AppLanguage.ml;
  }
}

/// Complete bilingual (Malayalam + English) string catalog.
class AppStrings {
  final AppLanguage lang;

  const AppStrings(this.lang);

  bool get isMl => lang == AppLanguage.ml;

  String get appTitle =>
      isMl ? 'കള്ളനും പോലീസും' : 'Kallanum Policum';
  String get appFullBrand => 'കള്ളനും പോലീസും - kallan & police';
  String get appSubtitle => isMl
      ? 'ഇന്റർനെറ്റില്ലാതെ വൈ-ഫൈ ഹോട്ട്‌സ്‌പോട്ട് വഴി മൾട്ടിപ്ലെയർ ഗെയിം'
      : 'Offline Multiplayer over Local Wi-Fi Hotspot';

  String get updateAvailableTitle =>
      isMl ? 'പുതിയ അപ്‌ഡേറ്റ് ലഭ്യമാണ്!' : 'New Update Available!';
  String updateAvailableBody(String version) => isMl
      ? 'GitHub-ൽ പുതിയ പതിപ്പ് ($version) ലഭ്യമാണ്. ഇപ്പോൾ അപ്‌ഡേറ്റ് ചെയ്യണോ?'
      : 'A newer version ($version) is available on GitHub. Update now?';
  String get updateNowBtn => isMl ? 'അപ്‌ഡേറ്റ് ചെയ്യുക' : 'Update Now';
  String get downloadingUpdate =>
      isMl ? 'അപ്‌ഡേറ്റ് ഡൗൺലോഡ് ചെയ്യുന്നു...' : 'Downloading update...';
  String get installPermissionPrompt => isMl
      ? 'ഇൻസ്റ്റാൾ ചെയ്യാൻ "Allow from this source" ഓൺ ചെയ്ത് വീണ്ടും അപ്‌ഡേറ്റ് അമർത്തുക.'
      : 'Please enable "Allow from this source" and tap Update again.';

  String get yourName => isMl ? 'നിങ്ങളുടെ പേര്' : 'Your Name';
  String get enterNameHint => isMl ? 'പേര് നൽകുക...' : 'Enter your name...';
  String get nameRequired => isMl ? 'ദയവായി നിങ്ങളുടെ പേര് നൽകുക' : 'Please enter your name';

  String get hostGame => isMl ? 'റൂം തുടങ്ങുക (ഹോസ്റ്റ്)' : 'Create Room (Host)';
  String get hostGameDesc => isMl
      ? 'ഹോട്ട്‌സ്‌പോട്ട് ഓൺ ചെയ്ത് മറ്റുള്ളവരെ ക്ഷണിക്കുക'
      : 'Start hotspot & invite nearby players';
  String get joinGame => isMl ? 'റൂമിൽ ചേരുക' : 'Join Room';
  String get joinGameDesc => isMl
      ? 'ഹോസ്റ്റിന്റെ വൈ-ഫൈയിൽ കണക്റ്റ് ചെയ്ത് ചേരുക'
      : 'Connect to host Wi-Fi & discover room';

  String get gameHistory => isMl ? 'കളിച്ച കളികൾ' : 'Match History';
  String get howToPlay => isMl ? 'കളിക്കുന്ന വിധം' : 'How to Play';
  String get languageLabel => isMl ? 'ഭാഷ: മലയാളം' : 'Language: English';
  String get soundOn => isMl ? 'ശബ്ദം: ഓൺ' : 'Sound: On';
  String get soundOff => isMl ? 'ശബ്ദം: ഓഫ്' : 'Sound: Off';

  // Create Room & Hotspot
  String get createRoomTitle => isMl ? 'പുതിയ റൂം തുടങ്ങുക' : 'Create Game Room';
  String get roomNameLabel => isMl ? 'റൂമിന്റെ പേര്' : 'Room Name';
  String get defaultRoomName => isMl ? 'കള്ളനും പോലീസും റൂം' : 'Kallanum Policum Room';
  String get maxPlayersLabel => isMl ? 'പരമാവധി കളിക്കാർ' : 'Max Players';
  String get roundsLabel => isMl ? 'റൗണ്ടുകൾ' : 'Rounds';
  String get unlimited => isMl ? 'അൺലിമിറ്റഡ്' : 'Unlimited';
  String get roundTimerLabel => isMl ? 'റൗണ്ട് സമയം' : 'Round Timer';
  String get noTimer => isMl ? 'സമയപരിധിയില്ല' : 'No Limit';
  String get secondsShort => isMl ? 'സെക്കൻഡ്' : 'sec';

  String get hotspotSetupTitle => isMl ? 'ഓഫ്‌ലൈൻ വൈ-ഫൈ ഹോട്ട്‌സ്‌പോട്ട്' : 'Offline Wi-Fi Hotspot';
  String get startLocalHotspot => isMl ? 'ലോക്കൽ ഹോട്ട്‌സ്‌പോട്ട് ഓൺ ചെയ്യുക' : 'Start Local-Only Hotspot';
  String get stopLocalHotspot => isMl ? 'ഹോട്ട്‌സ്‌പോട്ട് നിർത്തുക' : 'Stop Hotspot';
  String get openPhoneHotspot =>
      isMl ? 'ഫോൺ ഹോട്ട്‌സ്‌പോട്ട് സെറ്റിംഗ്സ്' : 'Phone Hotspot Settings';
  String get openAppSettingsBtn =>
      isMl ? 'ആപ്പ് അനുമതികൾ തുറക്കുക' : 'Open App Settings';
  String get enableLocationBtn =>
      isMl ? 'ലൊക്കേഷൻ ഓൺ ചെയ്യുക' : 'Turn On Location';
  String get cameraPermissionError => isMl
      ? 'QR സ്കാൻ ചെയ്യാൻ കാമറ അനുമതി ആവശ്യമാണ്.'
      : 'Camera permission is required to scan the Host QR code.';
  String get hotspotActive => isMl ? 'ഹോട്ട്‌സ്‌പോട്ട് സജീവമാണ്' : 'Hotspot Active';
  String get hotspotInstructions => isMl
      ? 'മറ്റ് കളിക്കാർ നിങ്ങളുടെ ഫോണിന്റെ വൈ-ഫൈ ഹോട്ട്‌സ്‌പോട്ടുമായി കണക്റ്റ് ചെയ്യണം. ഇന്റർനെറ്റോ മൊബൈൽ ഡാറ്റയോ ആവശ്യമില്ല.'
      : 'Other players connect to your phone Wi-Fi hotspot. No internet or mobile data needed.';
  String get ssidLabel => isMl ? 'വൈ-ഫൈ പേര് (SSID)' : 'Wi-Fi Name (SSID)';
  String get passwordLabel => isMl ? 'പാസ്‌വേഡ്' : 'Password';
  String get hostIpLabel => isMl ? 'ഹോസ്റ്റ് IP' : 'Host IP';
  String get launchLobby => isMl ? 'ലോബി തുടങ്ങുക' : 'Open Lobby';

  // Join Room
  String get joinRoomTitle => isMl ? 'റൂമിൽ ചേരുക' : 'Join Game Room';
  String get nearbyRooms => isMl ? 'സമീപത്തുള്ള റൂമുകൾ' : 'Discovered Rooms';
  String get scanningRooms => isMl ? 'റൂമുകൾ തിരയുന്നു...' : 'Scanning local Wi-Fi for rooms...';
  String get noRoomsFound => isMl
      ? 'റൂമുകളൊന്നും കണ്ടെത്തിയില്ല.\nഹോസ്റ്റിന്റെ ഹോട്ട്‌സ്‌പോട്ടുമായി കണക്റ്റ് ചെയ്തിട്ടുണ്ടെന്ന് ഉറപ്പാക്കുക.'
      : 'No rooms found yet.\nMake sure you are connected to the host Wi-Fi hotspot.';
  String get rescan => isMl ? 'വീണ്ടും തിരയുക' : 'Rescan';
  String get manualJoinTitle => isMl ? 'ഹോസ്റ്റ് IP / റൂം കോഡ് വഴി ചേരുക' : 'Join via Room Code / Host IP';
  String get hostIpHint => isMl ? 'ഉദാ: 192.168.43.1' : 'e.g. 192.168.43.1';
  String get roomCodeLabel => isMl ? 'റൂം കോഡ്' : 'Room Code';
  String get connectBtn => isMl ? 'കണക്റ്റ് ചെയ്യുക' : 'Connect';
  String get connecting => isMl ? 'കണക്റ്റ് ചെയ്യുന്നു...' : 'Connecting...';
  String get scanQrBtn =>
      isMl ? 'QR സ്കാൻ ചെയ്ത് വൈ-ഫൈ കണക്റ്റ് ചെയ്യുക' : 'Scan Hotspot QR to Connect';
  String get scanQrTitle =>
      isMl ? 'ഹോട്ട്‌സ്‌പോട്ട് QR സ്കാൻ ചെയ്യുക' : 'Scan Host Hotspot QR';
  String get scanQrSubtitle => isMl
      ? 'ഹോസ്റ്റിന്റെ സ്ക്രീനിലെ QR കോഡ് കാമറയ്ക്ക് മുന്നിൽ പിടിക്കുക (പാസ്‌വേഡ് ടൈപ്പ് ചെയ്യേണ്ടതില്ല).'
      : 'Point camera at the Host QR code — connects to Wi-Fi without typing password.';
  String get wifiQrTitle =>
      isMl ? 'കണക്റ്റ് ചെയ്യാൻ ഈ QR സ്കാൻ ചെയ്യുക' : 'Scan QR to Join Hotspot';
  String get wifiQrHint => isMl
      ? 'പാസ്‌വേഡ് ടൈപ്പ് ചെയ്യാതെ മറ്റ് ഫോണുകളിൽ Join Room → Scan Hotspot QR വഴി കണക്റ്റ് ചെയ്യാം.'
      : 'Other phones can open Join Room → Scan Hotspot QR to connect without typing the password.';
  String get connectingWifi =>
      isMl ? 'വൈ-ഫൈ കണക്റ്റ് ചെയ്യുന്നു...' : 'Connecting to Host Wi-Fi...';
  String wifiConnectedMsg(String ssid) => isMl
      ? '$ssid-മായി കണക്റ്റ് ചെയ്തു! റൂം തിരയുന്നു...'
      : 'Connected to $ssid! Discovering room...';
  String wifiFallbackMsg(String ssid) => isMl
      ? 'പാസ്‌വേഡ് കോപ്പി ചെയ്തു! വൈ-ഫൈ ലിസ്റ്റിൽ $ssid തിരഞ്ഞെടുക്കുക.'
      : 'Password copied to clipboard! Select $ssid in Wi-Fi settings.';
  String get invalidQrMsg =>
      isMl ? 'സാധുവായ വൈ-ഫൈ QR കോഡ് അല്ല' : 'Not a valid Wi-Fi QR code';
  String get showQrBtn => isMl ? 'വൈ-ഫൈ QR കാണിക്കുക' : 'Show Wi-Fi QR';

  String get joinWifiHint => isMl
      ? 'ആദ്യം ഹോസ്റ്റിന്റെ വൈ-ഫൈ ഹോട്ട്‌സ്‌പോട്ടുമായി കണക്റ്റ് ചെയ്യുക, തുടർന്ന് താഴെ റൂം തിരഞ്ഞെടുക്കുക.'
      : 'First connect your phone Wi-Fi to the host hotspot, then tap a room below.';

  // Lobby & Character Customization
  String get lobbyTitle => isMl ? 'ഗെയിം ലോബി' : 'Game Lobby';
  String get playersJoined => isMl ? 'കളിക്കാർ' : 'Players';
  String get waitingForPlayers => isMl
      ? 'കുറഞ്ഞത് 4 കളിക്കാർ വേണം'
      : 'Minimum 4 players required to start';
  String get startGame => isMl ? 'കളി തുടങ്ങുക' : 'Start Game';
  String get waitingForHostStart => isMl
      ? 'ഹോസ്റ്റ് കളി തുടങ്ങുന്നത് കാത്തിരിക്കുന്നു...'
      : 'Waiting for host to start the game...';
  String get leaveRoom => isMl ? 'റൂം വിടുക' : 'Leave Room';
  String get closeRoom => isMl ? 'റൂം അവസാനിപ്പിക്കുക' : 'Close Room';
  String get shareCodeHint => isMl
      ? 'മറ്റുള്ളവർക്ക് ചേരാൻ റൂം കോഡോ IP യോ നൽകുക'
      : 'Share Room Code or IP with players on your hotspot';

  String get charactersTab => isMl ? 'കഥാപാത്രങ്ങൾ' : 'Characters';
  String get playersTab => isMl ? 'കളിക്കാർ' : 'Players';
  String get settingsTab => isMl ? 'സെറ്റിംഗ്സ്' : 'Settings';

  String get mandatoryRolesTitle => isMl ? 'നിർബന്ധിത കഥാപാത്രങ്ങൾ (4)' : 'Mandatory Characters (4)';
  String get customRolesTitle => isMl ? 'അധിക കഥാപാത്രങ്ങൾ' : 'Custom Characters';
  String get addCustomRole => isMl ? 'പുതിയ കഥാപാത്രം ചേർക്കുക' : 'Add Custom Character';
  String get autoFillRoles => isMl ? 'സാമ്പിൾ കഥാപാത്രങ്ങൾ ചേർക്കുക' : 'Auto-fill Sample Roles';
  String get lockDefaultPointsLabel => isMl ? 'ഡിഫോൾട്ട് പോയിന്റുകൾ ലോക്ക് ചെയ്യുക' : 'Lock Default Character Points';
  String get allowDuplicatesLabel => isMl ? 'ഡ്യൂപ്ലിക്കേറ്റ് കഥാപാത്രങ്ങൾ അനുവദിക്കുക' : 'Allow Duplicate Custom Roles';
  String get saveRolesLabel => isMl ? 'അധിക കഥാപാത്രങ്ങൾ സേവ് ചെയ്യുക' : 'Custom characters auto-saved for next games';
  String get roleNameEn => isMl ? 'പേര് (English)' : 'Name (English)';
  String get roleNameMl => isMl ? 'പേര് (മലയാളം)' : 'Name (Malayalam)';
  String get pointsLabel => isMl ? 'പോയിന്റുകൾ' : 'Points';
  String get emojiLabel => isMl ? 'ഐക്കൺ / ഇമോജി' : 'Emoji';
  String get saveBtn => isMl ? 'സേവ് ചെയ്യുക' : 'Save';
  String get cancelBtn => isMl ? 'റദ്ദാക്കുക' : 'Cancel';
  String get editBtn => isMl ? 'തിരുത്തുക' : 'Edit';
  String get deleteBtn => isMl ? 'നീക്കം ചെയ്യുക' : 'Delete';

  // Role Screen
  String get roundLabel => isMl ? 'റൗണ്ട്' : 'Round';
  String get yourSecretRole => isMl ? 'നിങ്ങളുടെ രഹസ്യ കഥാപാത്രം' : 'Your Secret Character';
  String get tapToReveal => isMl ? 'കാണാൻ കാർഡിൽ തൊടുക' : 'Tap card to reveal';
  String get keepSecretWarning => isMl
      ? 'മറ്റുള്ളവരെ കാണിക്കരുത്! കണ്ടതിനുശേഷം മറയ്ക്കുക.'
      : 'Keep it secret! Hide before returning to the group.';
  String get hideAndContinue => isMl ? 'മറച്ച് കളിയിലേക്ക് കടക്കുക' : 'Hide & Return to Game';
  String get policeSecretTip => isMl
      ? 'നിങ്ങളാണ് പോലീസ്! പൊതു സ്ക്രീനിൽ കള്ളനെ തിരഞ്ഞെടുക്കുക.'
      : 'You are the Police! Identify the Kallan on the game screen.';
  String get kallanSecretTip => isMl
      ? 'നിങ്ങളാണ് കള്ളൻ! പിടിയിലാകാതെ രക്ഷപ്പെടുക.'
      : 'You are the Kallan! Act innocent and avoid getting caught.';

  // Common Game Screen
  String get commonGameTitle => isMl ? 'കളി വേദി' : 'Game Arena';
  String get policeSelectKallan => isMl
      ? 'പോലീസ്! ആരാണ് കള്ളൻ എന്ന് തിരഞ്ഞെടുക്കുക'
      : 'Police! Select who you suspect is the Kallan';
  String get waitingPoliceGuess => isMl
      ? 'പോലീസ് കള്ളനെ തിരയുന്നു...'
      : 'Police is investigating and choosing a suspect...';
  String get confirmSuspectTitle => isMl ? 'കള്ളനെ ഉറപ്പിക്കുക' : 'Confirm Suspect';
  String confirmSuspectBody(String name) => isMl
      ? '$name ആണ് കള്ളൻ എന്ന് ഉറപ്പാണോ?'
      : 'Are you sure you want to accuse $name as the Kallan?';
  String get accuseBtn => isMl ? 'അറസ്റ്റ് ചെയ്യുക!' : 'Accuse!';
  String get proceedToGuessBtn => isMl ? 'പോലീസ് ഊഹം തുടങ്ങുക' : 'Start Police Guess';
  String get readyPlayersLabel => isMl ? 'കാർഡ് കണ്ടവർ' : 'Roles Viewed';
  String get timeRemaining => isMl ? 'ബാക്കി സമയം' : 'Time Left';

  // Round Result & Scoreboard
  String get policeWonRound => isMl ? 'പോലീസ് കള്ളനെ പിടിച്ചു!' : 'Police Caught the Kallan!';
  String get kallanWonRound => isMl ? 'കള്ളൻ രക്ഷപ്പെട്ടു!' : 'The Kallan Escaped!';
  String get timeoutRound => isMl ? 'സമയം കഴിഞ്ഞു! കള്ളൻ രക്ഷപ്പെട്ടു!' : 'Time Up! The Kallan Escaped!';
  String get revealedRoles => isMl ? 'കഥാപാത്രങ്ങളും പോയിന്റുകളും' : 'Revealed Roles & Points';
  String get leaderboardTitle => isMl ? 'മൊത്തം സ്കോർ ബോർഡ്' : 'Cumulative Leaderboard';
  String get nextRoundBtn => isMl ? 'അടുത്ത റൗണ്ട്' : 'Next Round';
  String get finishMatchBtn => isMl ? 'കളി അവസാനിപ്പിക്കുക' : 'Finish Match';
  String get matchOverTitle => isMl ? 'കളി പൂർത്തിയായി!' : 'Match Complete!';
  String get winnerLabel => isMl ? 'വിജയി' : 'Champion';
  String get playAgainBtn => isMl ? 'വീണ്ടും കളിക്കുക' : 'Play Again';
  String get backHomeBtn => isMl ? 'ഹോമിലേക്ക് മടങ്ങുക' : 'Back to Home';

  // History & Rules
  String get noHistory => isMl ? 'ഇതുവരെ കളിച്ച ചരിത്രമില്ല' : 'No matches played yet.';
  String get clearHistory => isMl ? 'ചരിത്രം മായ്ക്കുക' : 'Clear History';
  String get rulesOverview => isMl
      ? '1. ഹോസ്റ്റ് വൈ-ഫൈ ഹോട്ട്‌സ്‌പോട്ട് ഓൺ ചെയ്ത് റൂം തുടങ്ങുന്നു.\n'
          '2. മറ്റുള്ളവർ ആ വൈ-ഫൈയിൽ കണക്റ്റ് ചെയ്ത് റൂമിൽ ചേരുന്നു (ഇന്റർനെറ്റ് വേണ്ട).\n'
          '3. ഓരോ റൗണ്ടിലും രാജാവ് (1000), മന്ത്രി (800), പോലീസ് (500), കള്ളൻ (0) + അധിക കഥാപാത്രങ്ങൾ എന്നിവ രഹസ്യമായി പങ്കിടുന്നു.\n'
          '4. പോലീസ് കള്ളനെ കൃത്യമായി കണ്ടെത്തിയാൽ പോലീസിന് പോയിന്റ് ലഭിക്കും; തെറ്റിയാൽ പോലീസിന്റെ പോയിന്റ് കള്ളന് ലഭിക്കും!\n'
          '5. രാജാവും മന്ത്രിയും മറ്റ് കഥാപാത്രങ്ങളും അവരുടെ പോയിന്റുകൾ നേടും.'
      : '1. Host starts a Local Wi-Fi Hotspot and creates a room.\n'
          '2. Other players connect to the host Wi-Fi and join (zero internet required).\n'
          '3. Each round distributes Raja (1000), Manthri (800), Police (500), Kallan (0), plus custom roles privately.\n'
          '4. If the Police catches the Kallan, Police earns their points; if wrong, Kallan steals the Police points!\n'
          '5. Supporting characters keep their configured points every round.';
}
