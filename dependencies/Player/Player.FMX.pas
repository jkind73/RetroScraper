unit Player.FMX;

interface

uses
  System.Classes, FMX.Controls, FMX.Types, FMX.Media, Player.Types;

type
  TPlayerErrorEvent = procedure(Sender: TObject; const MessageText: string) of object;

  TPlayerControl = class(TControl)
  private
    FMediaPlayer: TMediaPlayer;
    FVideoControl: TMediaPlayerControl;
    FTimer: TTimer;
    FSnapshot: TPlayerSnapshot;
    FDurationSeconds: Double;
    FPositionSeconds: Double;
    FOnPositionChanged: TNotifyEvent;
    FOnError: TPlayerErrorEvent;
    procedure SyncTimes;
    procedure NotifyPositionChanged;
    procedure TimerTick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Open(const FileName: string; AutoPlay: Boolean = False);
    procedure Close;
    procedure Play;
    procedure Pause;
    procedure Seek(Seconds: Double);
    property Snapshot: TPlayerSnapshot read FSnapshot;
    property DurationSeconds: Double read FDurationSeconds;
    property PositionSeconds: Double read FPositionSeconds;
    property OnPositionChanged: TNotifyEvent read FOnPositionChanged write FOnPositionChanged;
    property OnError: TPlayerErrorEvent read FOnError write FOnError;
  end;

implementation

uses
  System.SysUtils, System.Math;

constructor TPlayerControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FMediaPlayer := TMediaPlayer.Create(Self);
  FVideoControl := TMediaPlayerControl.Create(Self);
  FVideoControl.Parent := Self;
  FVideoControl.Align := TAlignLayout.Client;
  FVideoControl.HitTest := False;
  FVideoControl.MediaPlayer := FMediaPlayer;
  FTimer := TTimer.Create(Self);
  FTimer.Interval := 200;
  FTimer.Enabled := False;
  FTimer.OnTimer := TimerTick;
  FSnapshot.State := TPlayerState.Idle;
end;

destructor TPlayerControl.Destroy;
begin
  Close;
  inherited Destroy;
end;

procedure TPlayerControl.SyncTimes;
begin
  if (FMediaPlayer <> nil) and (FMediaPlayer.Media <> nil) then
  begin
    FDurationSeconds := Max(0.0, FMediaPlayer.Duration / MediaTimeScale);
    FPositionSeconds := EnsureRange(FMediaPlayer.CurrentTime / MediaTimeScale, 0.0, Max(0.0, FDurationSeconds));
  end
  else
  begin
    FDurationSeconds := 0;
    FPositionSeconds := 0;
  end;
end;

procedure TPlayerControl.NotifyPositionChanged;
begin
  if Assigned(FOnPositionChanged) then
    FOnPositionChanged(Self);
end;

procedure TPlayerControl.TimerTick(Sender: TObject);
begin
  if (FMediaPlayer = nil) or (FMediaPlayer.Media = nil) then
  begin
    FTimer.Enabled := False;
    Exit;
  end;
  SyncTimes;
  if (FSnapshot.State = TPlayerState.Playing) and (FMediaPlayer.State = TMediaState.Stopped) then
  begin
    FSnapshot.State := TPlayerState.Ended;
    FTimer.Enabled := False;
  end;
  NotifyPositionChanged;
end;

procedure TPlayerControl.Open(const FileName: string; AutoPlay: Boolean);
begin
  Close;
  if (FileName = '') or not FileExists(FileName) then
  begin
    if Assigned(FOnError) then
      FOnError(Self, 'Video file not found.');
    Exit;
  end;
  try
    FMediaPlayer.FileName := FileName;
    if (FMediaPlayer.Media = nil) or (FMediaPlayer.State = TMediaState.Unavailable) then
    begin
      Close;
      if Assigned(FOnError) then
        FOnError(Self, 'Unable to open video file.');
      Exit;
    end;
    SyncTimes;
    FSnapshot.State := TPlayerState.Ready;
    if AutoPlay then
      Play
    else
      NotifyPositionChanged;
  except
    on E: Exception do
    begin
      Close;
      if Assigned(FOnError) then
        FOnError(Self, E.Message);
    end;
  end;
end;

procedure TPlayerControl.Close;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  if FMediaPlayer <> nil then
  begin
    try
      FMediaPlayer.Stop;
    except
    end;
    try
      FMediaPlayer.Clear;
    except
    end;
  end;
  FSnapshot.State := TPlayerState.Idle;
  FDurationSeconds := 0;
  FPositionSeconds := 0;
end;

procedure TPlayerControl.Play;
begin
  if (FMediaPlayer = nil) or (FMediaPlayer.Media = nil) then
    Exit;
  if FSnapshot.State = TPlayerState.Ended then
    FMediaPlayer.CurrentTime := 0;
  FMediaPlayer.Play;
  FSnapshot.State := TPlayerState.Playing;
  FTimer.Enabled := True;
  SyncTimes;
  NotifyPositionChanged;
end;

procedure TPlayerControl.Pause;
begin
  if (FMediaPlayer = nil) or (FMediaPlayer.Media = nil) then
    Exit;
  FMediaPlayer.Stop;
  FTimer.Enabled := False;
  FSnapshot.State := TPlayerState.Paused;
  SyncTimes;
  NotifyPositionChanged;
end;

procedure TPlayerControl.Seek(Seconds: Double);
var
  Clamped: Double;
begin
  if (FMediaPlayer = nil) or (FMediaPlayer.Media = nil) then
    Exit;
  Clamped := EnsureRange(Seconds, 0.0, Max(0.0, FDurationSeconds));
  FMediaPlayer.CurrentTime := Round(Clamped * MediaTimeScale);
  FPositionSeconds := Clamped;
  if FSnapshot.State = TPlayerState.Ended then
    FSnapshot.State := TPlayerState.Paused;
  NotifyPositionChanged;
end;

end.
