unit Player.Types;

interface

{$SCOPEDENUMS ON}

type
  TPlayerState = (Idle, Ready, Playing, Paused, Ended);

  TPlayerSnapshot = record
    State: TPlayerState;
  end;

implementation

end.
