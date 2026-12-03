unit U_FindDuplicatesThread;

interface

uses
   System.Classes, System.SysUtils, System.Generics.Collections,
   U_Game;

type
   //Computes, in the background, the content key used to detect duplicate ROMs.
   //Pass 1 computes the cheap CRC32 for every game. Pass 2 only runs for the
   //CRC32 collision groups (i.e. games far apart in the list that share a CRC),
   //for which the heavier MD5/SHA1 are computed to confirm true duplication.
   //The result (ContentKeyMap) is produced in the thread and transferred to the
   //main thread on termination.
   TFindDuplicatesThread = class( TThread )
   private
      FProgressPos: Integer;
      FProgressMax: Integer;
      FProgressMsg: string;
      procedure SyncProgress;
   protected
      procedure Execute; override;
   public
      Games: TObjectList<TGame>;
      //Owned by the thread; set to nil on transfer so the thread does not free it.
      ContentKeyMap: TDictionary<TGame, string>;
      constructor Create;
      destructor Destroy; override;
   end;

implementation

uses
   F_Main;

constructor TFindDuplicatesThread.Create;
begin
   inherited Create( True );
   FreeOnTerminate:= True;
   ContentKeyMap:= TDictionary<TGame, string>.Create;
end;

destructor TFindDuplicatesThread.Destroy;
begin
   ContentKeyMap.Free;
   inherited;
end;

//Updates the progress bar and (when there is a pending message) the log from
//the main thread.
procedure TFindDuplicatesThread.SyncProgress;
begin
   Frm_Editor.ProgressBar.Visible:= True;
   Frm_Editor.ProgressBar.Max:= FProgressMax;
   Frm_Editor.ProgressBar.Position:= FProgressPos;
   if not FProgressMsg.IsEmpty then begin
      Frm_Editor.mLog.Lines.Add( FProgressMsg );
      FProgressMsg:= '';
   end;
end;

procedure TFindDuplicatesThread.Execute;
var
   _CrcByGame: TDictionary<TGame, string>;
   _CrcMembers: TDictionary<string, TObjectList<TGame>>;
   _MemberList: TObjectList<TGame>;
   _Game: TGame;
   _Key, _Crc, _Md5, _Sha1: string;
   _Idx, _CandidateCount, _VerifiedCount: Integer;
   _LogCount: Integer;
begin
   _CrcByGame:= TDictionary<TGame, string>.Create;
   _CrcMembers:= TDictionary<string, TObjectList<TGame>>.Create;
   try
      //Reserve an entry (possibly empty) for every game so lookups never fail.
      for _Game in Games do
         ContentKeyMap.AddOrSetValue( _Game, '' );

      //Pass 1: cheap CRC32 for every game.
      FProgressMax:= Games.Count * 2;
      FProgressPos:= 0;
      _LogCount:= 0;
      for _Idx:= 0 to Pred( Games.Count ) do begin
         _Game:= Games[_Idx];
         _Crc:= _Game.Crc32;
         if _Crc.IsEmpty then
            _Crc:= _Game.CalculateCrc32( _Game.PhysicalRomPath );
         _CrcByGame.AddOrSetValue( _Game, _Crc );
         if not _Crc.IsEmpty then begin
            if not _CrcMembers.TryGetValue( _Crc, _MemberList ) then begin
               _MemberList:= TObjectList<TGame>.Create( False );
               _CrcMembers.Add( _Crc, _MemberList );
            end;
            _MemberList.Add( _Game );
         end;

         Inc( FProgressPos );
         Inc( _LogCount );
         if _LogCount >= 100 then begin
            FProgressMsg:= 'FindDuplicates: hashed ' + IntToStr( FProgressPos ) +
                           ' / ' + IntToStr( Games.Count ) + ' ROMs (CRC32)...';
            Synchronize( SyncProgress );
            _LogCount:= 0;
         end;
      end;
      FProgressMsg:= 'FindDuplicates: CRC32 done for ' + IntToStr( Games.Count ) +
                     ' games.';
      Synchronize( SyncProgress );

      //Pass 2: verify CRC32 collision groups with MD5/SHA1.
      _CandidateCount:= 0;
      for _Key in _CrcMembers.Keys do
         if _CrcMembers[_Key].Count > 1 then
            Inc( _CandidateCount, _CrcMembers[_Key].Count );
      _VerifiedCount:= 0;

      for _Key in _CrcMembers.Keys do begin
         if _CrcMembers[_Key].Count <= 1 then begin
            //Single member: no duplicate possible, key is just its CRC32.
            ContentKeyMap[_CrcMembers[_Key][0]]:= _CrcByGame[_CrcMembers[_Key][0]];
            Continue;
         end;
         //Collision group: confirm with MD5/SHA1 before flagging as duplicate.
         FProgressMsg:= 'FindDuplicates: ' + IntToStr( _CrcMembers[_Key].Count ) +
                        ' games share CRC32 ' + _Key +
                        '; verifying MD5/SHA1...';
         Synchronize( SyncProgress );
         for _Game in _CrcMembers[_Key] do begin
            _Crc:= _CrcByGame[_Game];
            _Md5:= _Game.Md5;
            if _Md5.IsEmpty then
               _Md5:= _Game.CalculateMd5( _Game.PhysicalRomPath );
            _Sha1:= _Game.Sha1;
            if _Sha1.IsEmpty then
               _Sha1:= _Game.CalculateSha1( _Game.PhysicalRomPath );
            ContentKeyMap[_Game]:= _Md5 + '|' + _Sha1 + '|' + _Crc;

            Inc( FProgressPos );
            Inc( _VerifiedCount );
            if _CandidateCount <= 200 then begin
               FProgressMsg:= 'FindDuplicates: verified ' + IntToStr( _VerifiedCount ) +
                              ' / ' + IntToStr( _CandidateCount ) +
                              ' candidate ROMs with MD5/SHA1...';
               Synchronize( SyncProgress );
            end;
         end;
      end;

      if _CandidateCount > 0 then
         FProgressMsg:= 'FindDuplicates: verified ' + IntToStr( _CandidateCount ) +
                        ' candidate ROMs with MD5/SHA1 (done).'
      else
         FProgressMsg:= 'FindDuplicates: no CRC32 collisions found.';
      Synchronize( SyncProgress );
   finally
      _CrcByGame.Free;
      for _Key in _CrcMembers.Keys do
         _CrcMembers[_Key].Free;
      _CrcMembers.Free;
   end;
end;

end.