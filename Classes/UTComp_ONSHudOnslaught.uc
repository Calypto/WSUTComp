class UTComp_ONSHudOnslaught extends ONSHudOnslaught config (WSUTComp);


var UTComp_HUDSettings HUDSettings;
var UTComp_ONSPlayerReplicationInfo OPPRI;
var color TempColour;

struct NodeData
{
	var ONSPowerCore CurNode;
	var bool bDontShowNode;
};

var array<NodeData> NodeDataList;

var float RadarWidth, CenterRadarPosX, CenterRadarPosY;

var float LastCoreCheck;
var float LastVInfoUpdate;

// FAST-RADAR: UTComp_DrawRadarMapFast's GetConsoleFont result and what it was made for
var Font FastRadarFont;                 // FAST-RADAR
var float FastRadarFontClipX;           // FAST-RADAR
var int FastRadarFontSize;              // FAST-RADAR
var string FastRadarFontOverride;       // FAST-RADAR

// The stock radar settings (see SyncRadarSettings) as they were at the last sync
var config bool bStockRadarSynced;
var config float StockRadarScale, StockRadarTrans, StockIconScale, StockRadarPosX, StockRadarPosY;

#include Classes\Include\_HudCommon.uci

simulated event PostBeginPlay() {
    Super.PostBeginPlay();

    foreach AllObjects(class'UTComp_HUDSettings', HUDSettings)
        break;
    if (HUDSettings == none)
        Warn(self@"HUDSettings object not found!");

    SyncRadarSettings();
    SaveConfig();
}

// RadarScale, RadarTrans, IconScale, RadarPosX and RadarPosY are per-class config: this HUD
// keeps them in WSUTComp.ini, while the stock Onslaught HUD settings menu saves them to the
// stock ONSHUDOnslaught section (User.ini) outside a match, and to this HUD's section during
// one. Keep the two the same, whichever was changed last: the Stock* copies hold the stock
// values from the last sync, so a difference there means they were changed outside a match.
// Changes made during a match reach the stock section when the next HUD spawns.
simulated function SyncRadarSettings()
{
    local class<ONSHUDOnslaught> Stock;

    Stock = class'ONSHUDOnslaught';
    if (!bStockRadarSynced || Stock.default.RadarScale != StockRadarScale || Stock.default.RadarTrans != StockRadarTrans
        || Stock.default.IconScale != StockIconScale || Stock.default.RadarPosX != StockRadarPosX || Stock.default.RadarPosY != StockRadarPosY)
    {
        // first run, or changed outside a match: use the stock settings
        RadarScale = Stock.default.RadarScale;
        RadarTrans = Stock.default.RadarTrans;
        IconScale = Stock.default.IconScale;
        RadarPosX = Stock.default.RadarPosX;
        RadarPosY = Stock.default.RadarPosY;
    }
    else if (RadarScale != StockRadarScale || RadarTrans != StockRadarTrans || IconScale != StockIconScale
        || RadarPosX != StockRadarPosX || RadarPosY != StockRadarPosY)
    {
        // changed during a match: save them as the stock settings too
        Stock.default.RadarScale = RadarScale;
        Stock.default.RadarTrans = RadarTrans;
        Stock.default.IconScale = IconScale;
        Stock.default.RadarPosX = RadarPosX;
        Stock.default.RadarPosY = RadarPosY;
        Stock.static.StaticSaveConfig();
    }
    else
        return; // already the same

    bStockRadarSynced = true;
    StockRadarScale = Stock.default.RadarScale;
    StockRadarTrans = Stock.default.RadarTrans;
    StockIconScale = Stock.default.IconScale;
    StockRadarPosX = Stock.default.RadarPosX;
    StockRadarPosY = Stock.default.RadarPosY;
}

exec function NextStats()
{
    // Match the engine's draw priority: when local stats (F3) are up they render even
    // over the scoreboard, so cycle that screen rather than the hidden scoreboard.
    if (bShowLocalStats || ScoreBoard == none || bShowScoreBoard == false)
        Super.NextStats();
    else
        ScoreBoard.NextStats();
}

simulated function UpdatePrecacheMaterials()
{
	local int i;

    for (i=0; i<HUDSettings.UTCompCrosshairs.Length && HUDSettings.bEnableUTCompCrosshairs; i++ )
		Level.AddPrecacheMaterial(HUDSettings.UTCompCrosshairs[i].CrossTex);

    super.UpdatePrecacheMaterials();
}

simulated function DrawUTCompCrosshair (Canvas C)
{
    local int i;
    local float OldScale,OldW;
	local array<SpriteWidget> CHtexture;

	if ( PawnOwner.bSpecialCrosshair )
	{
		PawnOwner.SpecialDrawCrosshair( C );
		return;
	}

	if (!bCrosshairShow)
        return;

    for(i=0; i<HUDSettings.UTCompCrosshairs.Length; i++)
    {
        CHTexture.Length=i+1;
        CHTexture[i].WidgetTexture=HUDSettings.UTCompCrosshairs[i].CrossTex;
        CHTexture[i].RenderStyle=STY_Alpha;
        CHTexture[i].TextureCoords.X2=64;
        CHTexture[i].TextureCoords.Y2=64;
        CHTexture[i].TextureScale=HUDSettings.UTCompCrosshairs[i].CrossScale*0.50;
        CHTexture[i].DrawPivot=DP_MiddleMiddle;
        CHTexture[i].PosX=HUDSettings.UTCompCrosshairs[i].OffsetX;
        CHTexture[i].PosY=HUDSettings.UTCompCrosshairs[i].OffsetY;
        CHTexture[i].ScaleMode = SM_None;
        CHTexture[i].Scale=1.00;
        CHTexture[i].Tints[0]=HUDSettings.UTCompCrosshairs[i].CrossColor;
        CHTexture[i].Tints[1]=HUDSettings.UTCompCrosshairs[i].CrossColor;
    }

    if ( HUDSettings.bEnableCrosshairSizing && LastPickupTime > Level.TimeSeconds - 0.4 )
	{
		if ( LastPickupTime > Level.TimeSeconds - 0.2 )
			for(i=0; i<CHTexture.Length; i++)
                CHTexture[i].TextureScale *= (1 + 5 * (Level.TimeSeconds - LastPickupTime));
		else
			for(i=0; i<CHTexture.Length; i++)
                CHTexture[i].TextureScale *= (1 + 5 * (LastPickupTime + 0.4 - Level.TimeSeconds));
	}
    OldScale = HudScale;
    HudScale=1;
    OldW = C.ColorModulate.W;
    C.ColorModulate.W = 1;
    for(i=0; i<CHTexture.Length; i++)
        DrawCrosshairSprite(C, CHTexture[i]);
    C.ColorModulate.W = OldW;
	HudScale=OldScale;

	DrawEnemyName(C);
}

simulated function DrawCrosshair (Canvas C)
{
    DrawCrosshairChecked(C);
}

simulated function OldDrawCrosshair(Canvas C)
{
    local float NormalScale;
    local int i, CurrentCrosshair;
    local float OldScale,OldW, CurrentCrosshairScale;
    local color CurrentCrosshairColor;
	local SpriteWidget CHtexture;

	if ( PawnOwner.bSpecialCrosshair )
	{
		PawnOwner.SpecialDrawCrosshair( C );
		return;
	}

	if (!bCrosshairShow)
        return;

	if ( bUseCustomWeaponCrosshairs && (PawnOwner != None) && (PawnOwner.Weapon != None) )
	{
		CurrentCrosshair = PawnOwner.Weapon.CustomCrosshair;
		if (CurrentCrosshair == -1 || CurrentCrosshair == Crosshairs.Length)
		{
			CurrentCrosshair = CrosshairStyle;
			CurrentCrosshairColor = CrosshairColor;
			CurrentCrosshairScale = CrosshairScale;
		}
		else
		{
			CurrentCrosshairColor = PawnOwner.Weapon.CustomCrosshairColor;
			CurrentCrosshairScale = PawnOwner.Weapon.CustomCrosshairScale;
			if ( PawnOwner.Weapon.CustomCrosshairTextureName != "" )
			{
				if ( PawnOwner.Weapon.CustomCrosshairTexture == None )
				{
					PawnOwner.Weapon.CustomCrosshairTexture = Texture(DynamicLoadObject(PawnOwner.Weapon.CustomCrosshairTextureName,class'Texture'));
					if ( PawnOwner.Weapon.CustomCrosshairTexture == None )
					{
						log(PawnOwner.Weapon$" custom crosshair texture not found!");
						PawnOwner.Weapon.CustomCrosshairTextureName = "";
					}
				}
				CHTexture = Crosshairs[0];
				CHTexture.WidgetTexture = PawnOwner.Weapon.CustomCrosshairTexture;
			}
		}
	}
	else
	{
		CurrentCrosshair = CrosshairStyle;
		CurrentCrosshairColor = CrosshairColor;
		CurrentCrosshairScale = CrosshairScale;
	}

	CurrentCrosshair = Clamp(CurrentCrosshair, 0, Crosshairs.Length - 1);

    NormalScale = Crosshairs[CurrentCrosshair].TextureScale;
	if ( CHTexture.WidgetTexture == None )
		CHTexture = Crosshairs[CurrentCrosshair];
    CHTexture.TextureScale *= 0.5 * CurrentCrosshairScale;

    for( i = 0; i < ArrayCount(CHTexture.Tints); i++ )
        CHTexture.Tints[i] = CurrentCrossHairColor;

	if (  HUDSettings.bEnableCrosshairSizing && LastPickupTime > Level.TimeSeconds - 0.4 )
	{
		if ( LastPickupTime > Level.TimeSeconds - 0.2 )
			CHTexture.TextureScale *= (1 + 5 * (Level.TimeSeconds - LastPickupTime));
		else
			CHTexture.TextureScale *= (1 + 5 * (LastPickupTime + 0.4 - Level.TimeSeconds));
	}
    OldScale = HudScale;
    HudScale=1;
    OldW = C.ColorModulate.W;
    C.ColorModulate.W = 1;
    DrawCrosshairSprite(C, CHTexture);
    C.ColorModulate.W = OldW;
	HudScale=OldScale;
    CHTexture.TextureScale = NormalScale;

	DrawEnemyName(C);
}

simulated function DrawTimer(Canvas C)
{
	local GameReplicationInfo GRI;
	local int Minutes, Hours, Seconds;
    local UTComp_Warmup uWarmup;

	GRI = PlayerOwner.GameReplicationInfo;
    if(BS_xPlayer(PlayerOwner)!=None)
    {
        if(BS_xPlayer(PlayerOwner).uWarmup!=None)
           uWarmup=BS_xPlayer(PlayerOwner).uWarmup;
    }

    if(GRI.TimeLimit==0)
        Seconds=GRI.ElapsedTime;
    else if(GRI.RemainingTime>0 || GRI.ElapsedTime<60 || (uWarmup!=None && uWarmup.bInWarmup))
        Seconds=GRI.RemainingTime;
    else
        Seconds=GRI.ElapsedTime-GRI.TimeLimit*60-1;

	TimerBackground.Tints[TeamIndex] = HudColorBlack;
    TimerBackground.Tints[TeamIndex].A = 150;

	DrawSpriteWidget( C, TimerBackground);
	DrawSpriteWidget( C, TimerBackgroundDisc);
	DrawSpriteWidget( C, TimerIcon);

	TimerMinutes.OffsetX = default.TimerMinutes.OffsetX - 80;
	TimerSeconds.OffsetX = default.TimerSeconds.OffsetX - 80;
	TimerDigitSpacer[0].OffsetX = Default.TimerDigitSpacer[0].OffsetX;
	TimerDigitSpacer[1].OffsetX = Default.TimerDigitSpacer[1].OffsetX;

	if( Seconds > 3600 )
    {
        Hours = Seconds / 3600;
        Seconds -= Hours * 3600;

		DrawNumericWidget( C, TimerHours, DigitsBig);
        TimerHours.Value = Hours;

		if(Hours>9)
		{
			TimerMinutes.OffsetX = default.TimerMinutes.OffsetX;
			TimerSeconds.OffsetX = default.TimerSeconds.OffsetX;
		}
		else
		{
			TimerMinutes.OffsetX = default.TimerMinutes.OffsetX -40;
			TimerSeconds.OffsetX = default.TimerSeconds.OffsetX -40;
			TimerDigitSpacer[0].OffsetX = Default.TimerDigitSpacer[0].OffsetX - 32;
			TimerDigitSpacer[1].OffsetX = Default.TimerDigitSpacer[1].OffsetX - 32;
		}
		DrawSpriteWidget( C, TimerDigitSpacer[0]);
	}
	DrawSpriteWidget( C, TimerDigitSpacer[1]);

	Minutes = Seconds / 60;
    Seconds -= Minutes * 60;

    TimerMinutes.Value = Min(Minutes, 60);
	TimerSeconds.Value = Min(Seconds, 60);

	DrawNumericWidget( C, TimerMinutes, DigitsBig);
	DrawNumericWidget( C, TimerSeconds, DigitsBig);
}

// Not the in play map, this is when the player has the menu open
simulated function DrawRadarMapVehicles(Canvas C, float CenterPosX, float CenterPosY, float RadarWidth, bool bShowDisabledNodes)
{
	local float PawnIconSize, PlayerIconSize, CoreIconSize, MapScale, OldHudScale;
	local vector HUDLocation;
	local int i;
	local plane SavedModulation;
    local bool bShouldDrawVehicles;
    local float U, V;
    
    OldHudScale=HudScale;

    if (PlayerOwner.Level.TimeSeconds - LastVInfoUpdate > 3.0)
	{
		LastVInfoUpdate = PlayerOwner.Level.TimeSeconds;

        BS_xPlayer(PlayerOwner).GetVInfoUpdate();
	}

	SavedModulation = C.ColorModulate;

    C.ColorModulate.X = 1;
	C.ColorModulate.Y = 1;
	C.ColorModulate.Z = 1;
	C.ColorModulate.W = 1;

	// Make sure that the canvas style is alpha
	C.Style = ERenderStyle.STY_Alpha;

	if (PawnOwner != None)
	{
		MapCenter.X = 0.0;
		MapCenter.Y = 0.0;
	}
	else
	{
		MapCenter = vect(0,0,0);
	}

	CoreIconSize = IconScale * 16 * C.ClipX * HUDScale/1600;
	PawnIconSize = CoreIconSize * 0.5;
	PlayerIconSize = CoreIconSize * 1.5;
    MapScale = RadarWidth / RadarRange;
    // big hack, need to figure out which map we are drawing, the big one in menu or the little one on hud
    // alternative is to override like 3 other classes and replace them 
    bShouldDrawVehicles=C.ClipX / CenterPosX >= 1.5;
    OPPRI = UTComp_ONSPlayerReplicationInfo(PlayerOwner.PlayerReplicationInfo);
    if(OPPRI != none && bShouldDrawVehicles)
    {
        HudScale=1.0;
        for (i=0; i<OPPRI.ClientVSpawnList.Length; i++)
        {
            if (OPPRI.ClientVSpawnList[i].CurFactoryTeam == PlayerOwner.GetTeamNum() && OPPRI.ClientVSpawnList[i].bSpawned)
            {
                HUDLocation = OPPRI.ClientVSpawnList[i].Factory.Location - MapCenter;

                //draw larger black icon for outline
                C.SetPos(CenterPosX + (HUDLocation.X * MapScale) - (PlayerIconSize * 0.35) + 1.0, CenterPosY + (HUDLocation.Y * MapScale) - (PlayerIconSize * 0.35) + 1.0);
                C.DrawColor.R = 0;
                C.DrawColor.G = 0;
                C.DrawColor.B = 0;
                C.DrawColor.A = 255;
                C.DrawTile(Material'NewHUDIcons', PlayerIconSize * 0.35, PlayerIconSize * 0.35, U, V, 32, 32);

                //draw colored icon
                C.SetPos(CenterPosX + (HUDLocation.X * MapScale) - (PlayerIconSize * 0.25), CenterPosY + (HUDLocation.Y * MapScale) - (PlayerIconSize * 0.25));
                SetRadarVehicleData(OPPRI.ClientVSpawnList[i].VehicleClass, C.DrawColor);
                C.DrawColor.A = 255;
                C.DrawTile(Material'NewHUDIcons', PlayerIconSize * 0.25, PlayerIconSize * 0.25, U, V, 32, 32);
            }
        }    
        HudScale=OldHudScale;
    }

    C.ColorModulate = SavedModulation;
}

simulated function UTComp_DrawRadarMap(Canvas C, float CenterPosX, float CenterPosY, float RadarWidth, bool bShowDisabledNodes, bool bIsTab)
{
	local float PawnIconSize, PlayerIconSize, CoreIconSize, MapScale, MapRadarWidth;
	local vector HUDLocation;
	local FinalBlend PlayerIcon;
	local Actor A;
	local ONSPowerCore CurCore;
	local int i;
	local plane SavedModulation;

	SavedModulation = C.ColorModulate;

	C.ColorModulate.X = 1;
	C.ColorModulate.Y = 1;
	C.ColorModulate.Z = 1;
	C.ColorModulate.W = 1;

	// Make sure that the canvas style is alpha
	C.Style = ERenderStyle.STY_Alpha;

	MapRadarWidth = RadarWidth;
    if (PawnOwner != None)
    {
//    	MapCenter.X = FClamp(PawnOwner.Location.X, -RadarMaxRange + RadarRange, RadarMaxRange - RadarRange);
//    	MapCenter.Y = FClamp(PawnOwner.Location.Y, -RadarMaxRange + RadarRange, RadarMaxRange - RadarRange);
        MapCenter.X = 0.0;
        MapCenter.Y = 0.0;
    }
    else
        MapCenter = vect(0,0,0);

	HUDLocation.X = RadarWidth;
	HUDLocation.Y = RadarRange;
	HUDLocation.Z = RadarTrans;

	DrawMapImage( C, Level.RadarMapImage, CenterPosX, CenterPosY, MapCenter.X, MapCenter.Y, HUDLocation );

	if (Node == None)
		return;

	CurCore = Node;
	do
	{
		if ( CurCore.HasHealthBar() )
			DrawHealthBar(C, CurCore, CurCore.Health, CurCore.DamageCapacity, HealthBarPosition);

		CurCore = CurCore.NextCore;
	} until ( CurCore == None || CurCore == Node );

	CoreIconSize = IconScale * 16 * C.ClipX * HUDScale/1600;
	PawnIconSize = CoreIconSize * 0.5;
	PlayerIconSize = CoreIconSize * 1.5;
    MapScale = MapRadarWidth/RadarRange;
    C.Font = GetConsoleFont(C);

	Node.UpdateHUDLocation( CenterPosX, CenterPosY, RadarWidth, RadarRange, MapCenter );
	for ( i = 0; i < PowerLinks.Length; i++ )
		PowerLinks[i].Render(C, ColorPercent, bShowDisabledNodes);

	CurCore = Node;
	do
	{
		if (!bShowDisabledNodes && (CurCore.CoreStage == 255 || CurCore.PowerLinks.Length == 0))	//hide unused powernodes
		{
			if (PlayerOwner==none || !PlayerOwner.bDemoOwner)
			{
				CurCore = CurCore.NextCore;
				continue;
			}
		}

		C.DrawColor = LinkColor[CurCore.DefenderTeamIndex];

		// Draw appropriate icon to represent the current state of this node
	    if (CurCore.bUnderAttack || (CurCore.CoreStage == 0 && CurCore.bSevered))
	    	DrawAttackIcon( C, CurCore, CurCore.HUDLocation, IconScale, HUDScale, ColorPercent );

		if (CurCore.bFinalCore)
			DrawCoreIcon( C, CurCore.HUDLocation, PowerCoreAttackable(CurCore), IconScale, HUDScale, ColorPercent );
		else
		{
			DrawNodeIcon( C, CurCore.HUDLocation, PowerCoreAttackable(CurCore), CurCore.CoreStage, IconScale, HUDScale, ColorPercent );
			DrawNodeLabel(C, CurCore.HUDLocation, IconScale, HUDScale, C.DrawColor, CurCore.NodeNum);
		}

		CurCore = CurCore.NextCore;

	} until ( CurCore == None || CurCore == Node );

    // Draw PlayerIcon
    if (PawnOwner != None)
    	A = PawnOwner;
    else if (PlayerOwner.IsInState('Spectating'))
        A = PlayerOwner;
    else if (PlayerOwner.Pawn != None)
    	A = PlayerOwner.Pawn;

    if (A != None)
    {
    	PlayerIcon = FinalBlend'CurrentPlayerIconFinal';
    	TexRotator(PlayerIcon.Material).Rotation.Yaw = -A.Rotation.Yaw - 16384;
        HUDLocation = A.Location - MapCenter;
        HUDLocation.Z = 0;
    	if (HUDLocation.X < (RadarRange * 0.95) && HUDLocation.Y < (RadarRange * 0.95))
    	{
        	C.SetPos( CenterPosX + HUDLocation.X * MapScale - PlayerIconSize * 0.5,
                          CenterPosY + HUDLocation.Y * MapScale - PlayerIconSize * 0.5 );

            C.DrawColor = C.MakeColor(40,255,40);
            C.DrawTile(PlayerIcon, PlayerIconSize, PlayerIconSize, 0, 0, 64, 64);
        }
    }


    if(!bIsTab)
    {
        UTComp_DrawRadarMapPawns(C, CenterPosX, CenterPosY, RadarWidth, RadarRange, RadarTrans, HUDScale, IconScale);
    }


//    // VERY SLOW DEBUGGING CODE for showing all the dynamic actors that exist in the level in real-time
//    ForEach DynamicActors(class'Actor', A)
//    {
//        if (A.IsA('Projectile')) //(A.IsA('Projector') || A.IsA('Emitter') || A.IsA('xEmitter'))
//        {
//            HUDLocation = A.Location - MapCenter;
//            HUDLocation.Z = 0;
//        	C.SetPos(CenterPosX + HUDLocation.X * MapScale - PlayerIconSize * 0.5 * 0.25, CenterPosY + HUDLocation.Y * MapScale - PlayerIconSize * 0.5 * 0.25);
//            C.DrawColor = C.MakeColor(255,255,0);
//            C.DrawTile(Material'NewHUDIcons', PlayerIconSize * 0.25, PlayerIconSize * 0.25, 0, 0, 32, 32);
//        }
//        if (A.IsA('Pawn'))
//        {
//            if (Pawn(A).PlayerReplicationInfo != None && Pawn(A).PlayerReplicationInfo.Team != None)
//            {
//                if (Pawn(A).PlayerReplicationInfo.Team.TeamIndex == 0)
//                    C.DrawColor = C.MakeColor(255,0,0);
//                else if (Pawn(A).PlayerReplicationInfo.Team.TeamIndex == 1)
//                    C.DrawColor = C.MakeColor(0,0,255);
//                else
//                    C.DrawColor = C.MakeColor(255,0,255);
//            }
//            else
//                C.DrawColor = C.MakeColor(255,255,255);
//
//            HUDLocation = A.Location - MapCenter;
//            HUDLocation.Z = 0;
//
//            if (A.IsA('Vehicle'))
//            {
//            	C.SetPos(CenterPosX + HUDLocation.X * MapScale - PlayerIconSize * 0.5 * 0.5, CenterPosY + HUDLocation.Y * MapScale - PlayerIconSize * 0.5 * 0.5);
//                C.DrawTile(Material'NewHUDIcons', PlayerIconSize * 0.5, PlayerIconSize * 0.5, 0, 0, 32, 32);
//            }
//            else
//            {
//            	C.SetPos(CenterPosX + HUDLocation.X * MapScale - PlayerIconSize * 0.5 * 0.25, CenterPosY + HUDLocation.Y * MapScale - PlayerIconSize * 0.5 * 0.25);
//                C.DrawTile(Material'NewHUDIcons', PlayerIconSize * 0.25, PlayerIconSize * 0.25, 0, 0, 32, 32);
//            }
//        }
//    }

    // Draw Border
    C.DrawColor = C.MakeColor(200,200,200);
	C.SetPos(CenterPosX - RadarWidth, CenterPosY - RadarWidth);
	C.DrawTile(BorderMat,
               RadarWidth * 2.0,
               RadarWidth * 2.0,
               0,
               0,
               256,
               256);

    if(bIsTab)
        DrawRadarMapVehicles(C, CenterPosX, CenterPosY, RadarWidth, bShowDisabledNodes);

    C.ColorModulate = SavedModulation;
}


// FAST-RADAR: UTComp_DrawRadarMap with the per-node and per-link helper calls written out in place
// (MutUTComp.bFastRadarMap). It draws exactly the same: the same expressions in the same order,
// the same draw order and the same final canvas color. Written out from stock ONSHUDOnslaught /
// ONSPowerCore / PowerLink: DrawHealthBar, UpdateHUDLocation, PowerLink.Render,
// PowerCoreAttackable, DrawAttackIcon, DrawCoreIcon, DrawNodeIcon and DrawNodeLabel. HasHealthBar
// and PoweredBy stay calls: node classes in maps override them (OnslaughtSpecials ONSPowerNodeSpecial).
// The camera is fetched once instead of per health bar: the HUD's calls are same-tick
// PlayerCalcView cache hits, so every call returned the same values. Canvas.SetPos and
// MakeColor are script functions that only set CurX/CurY and a color, so those are set directly.
simulated function UTComp_DrawRadarMapFast(Canvas C, float CenterPosX, float CenterPosY, float RadarWidth, bool bShowDisabledNodes, bool bIsTab) // FAST-RADAR
{                                                                                           // FAST-RADAR
	local float PlayerIconSize, CoreIconSize, MapScale, MapRadarWidth, RadarScaleFactor;    // FAST-RADAR
	local vector HUDLocation;                                                               // FAST-RADAR
	local FinalBlend PlayerIcon;                                                            // FAST-RADAR
	local Actor A;                                                                          // FAST-RADAR
	local ONSPowerCore CurCore;                                                             // FAST-RADAR
	local int i, Num, TensPlace;                                                            // FAST-RADAR
	local plane SavedModulation;                                                            // FAST-RADAR
	// health bars                                                                          // FAST-RADAR
	local byte HealthBarState;  // 0 not checked yet, 1 draw, 2 a menu is open              // FAST-RADAR
	local vector CameraLocation, CamDir, TargetLocation, HBScreenPos;                       // FAST-RADAR
	local rotator CameraRotation;                                                           // FAST-RADAR
	local float HealthPct;                                                                  // FAST-RADAR
	local color OldDrawColor;                                                               // FAST-RADAR
	local bool bDrawBar;                                                                    // FAST-RADAR
	// links                                                                                // FAST-RADAR
	local PowerLink Link;                                                                   // FAST-RADAR
	local byte Stage0, Stage1;                                                              // FAST-RADAR
	local color Color0, Color1, LineColor;                                                  // FAST-RADAR
	// node icons and labels                                                                // FAST-RADAR
	local bool bHaveTeam, bAttackable;                                                      // FAST-RADAR
	local byte OwnTeam, OtherTeam, Stage;                                                   // FAST-RADAR
	local float NodeAttackSize, CoreAttackSize, AttackIconSize;                             // FAST-RADAR
	local float Size075, Half075, Size175, Half175, Size2, Half2, Size3, Half3;             // FAST-RADAR
	local float LabelOffset, TensOffset, X, Y, U, V, UL, VL;                                // FAST-RADAR
	local float HX, HY, Xm1, Xp1, Ym1, Yp1;                                                 // FAST-RADAR
	local color HoldColor, SeveredColor, AttackColor, Black, Yellow;                       // FAST-RADAR
	local Material DigitTex;                                                                // FAST-RADAR

	SavedModulation = C.ColorModulate;

	C.ColorModulate.X = 1;
	C.ColorModulate.Y = 1;
	C.ColorModulate.Z = 1;
	C.ColorModulate.W = 1;

	// Make sure that the canvas style is alpha
	C.Style = ERenderStyle.STY_Alpha;

	MapRadarWidth = RadarWidth;
    if (PawnOwner != None)
    {
        MapCenter.X = 0.0;
        MapCenter.Y = 0.0;
    }
    else
        MapCenter = vect(0,0,0);

	HUDLocation.X = RadarWidth;
	HUDLocation.Y = RadarRange;
	HUDLocation.Z = RadarTrans;

	DrawMapImage( C, Level.RadarMapImage, CenterPosX, CenterPosY, MapCenter.X, MapCenter.Y, HUDLocation );

	if (Node == None)
		return;

	// Health bars (DrawHealthBar) and each node's radar position (UpdateHUDLocation) in one pass.
	// HUDLocation is only read by the links and icons below.
	RadarScaleFactor = RadarWidth/RadarRange;                                               // FAST-RADAR
	CurCore = Node;
	do
	{
		CurCore.HUDLocation.X = CenterPosX + (CurCore.Location.X - MapCenter.X) * RadarScaleFactor; // FAST-RADAR
		CurCore.HUDLocation.Y = CenterPosY + (CurCore.Location.Y - MapCenter.Y) * RadarScaleFactor; // FAST-RADAR

		if ( CurCore.HasHealthBar() )
		{
			// DrawHealthBar's menu check and camera, once per frame, on the first bar
			if (HealthBarState == 0)                                                        // FAST-RADAR
			{                                                                               // FAST-RADAR
				if (PlayerOwner.Player.GUIController.bActive)                               // FAST-RADAR
					HealthBarState = 2;                                                     // FAST-RADAR
				else                                                                        // FAST-RADAR
				{                                                                           // FAST-RADAR
					HealthBarState = 1;                                                     // FAST-RADAR
					C.GetCameraLocation(CameraLocation, CameraRotation);                    // FAST-RADAR
					CamDir = vector(CameraRotation);                                        // FAST-RADAR
				}                                                                           // FAST-RADAR
			}                                                                               // FAST-RADAR

			if (HealthBarState == 1)                                                        // FAST-RADAR
			{                                                                               // FAST-RADAR
				TargetLocation = CurCore.Location + vect(0,0,1) * HealthBarPosition;        // FAST-RADAR
				if (VSize(TargetLocation - CameraLocation) <= HealthBarViewDist)            // FAST-RADAR
				{                                                                           // FAST-RADAR
					bDrawBar = true;                                                        // FAST-RADAR
					HBScreenPos = C.WorldToScreen(TargetLocation);                          // FAST-RADAR
					if ((TargetLocation - CameraLocation) dot CamDir < 0 || HBScreenPos.X <= 0 || HBScreenPos.X >= C.SizeX || HBScreenPos.Y <= 0 || HBScreenPos.Y >= C.SizeY) // FAST-RADAR
					{                                                                       // FAST-RADAR
						TargetLocation = CurCore.Location + vect(0,0,1) * CurCore.CollisionHeight; // FAST-RADAR
						if ((TargetLocation - CameraLocation) dot CamDir < 0)               // FAST-RADAR
							bDrawBar = false;                                               // FAST-RADAR
						else                                                                // FAST-RADAR
						{                                                                   // FAST-RADAR
							HBScreenPos = C.WorldToScreen(TargetLocation);                  // FAST-RADAR
							if (HBScreenPos.X <= 0 || HBScreenPos.X >= C.ClipX || HBScreenPos.Y <= 0 || HBScreenPos.Y >= C.ClipY) // FAST-RADAR
								bDrawBar = false;                                           // FAST-RADAR
						}                                                                   // FAST-RADAR
					}                                                                       // FAST-RADAR

					if (bDrawBar && FastTrace(TargetLocation, CameraLocation))              // FAST-RADAR
					{                                                                       // FAST-RADAR
						OldDrawColor = C.DrawColor;                                         // FAST-RADAR
						C.DrawColor = WhiteColor;                                           // FAST-RADAR
						C.CurX = HBScreenPos.X - HealthBarWidth * 0.5; C.CurY = HBScreenPos.Y;      // FAST-RADAR
						C.DrawTileStretched(HealthBarBackMat, HealthBarWidth, HealthBarHeight); // FAST-RADAR

						HealthPct = 1.0f * CurCore.Health / CurCore.DamageCapacity;         // FAST-RADAR
						if (HealthPct < 0.35)                                               // FAST-RADAR
							C.DrawColor = RedColor;                                         // FAST-RADAR
						else if (HealthPct < 0.70)                                          // FAST-RADAR
							C.DrawColor = GoldColor;                                        // FAST-RADAR
						else                                                                // FAST-RADAR
							C.DrawColor = GreenColor;                                       // FAST-RADAR

						C.CurX = HBScreenPos.X - HealthBarWidth * 0.5; C.CurY = HBScreenPos.Y;      // FAST-RADAR
						C.DrawTileStretched(HealthBarMat, HealthBarWidth * HealthPct, HealthBarHeight); // FAST-RADAR
						C.DrawColor = OldDrawColor;                                         // FAST-RADAR
					}                                                                       // FAST-RADAR
				}                                                                           // FAST-RADAR
			}                                                                               // FAST-RADAR
		}

		CurCore = CurCore.NextCore;
	} until ( CurCore == None || CurCore == Node );

	CoreIconSize = IconScale * 16 * C.ClipX * HUDScale/1600;
	PlayerIconSize = CoreIconSize * 1.5;
    MapScale = MapRadarWidth/RadarRange;

	// GetConsoleFont reads only these, so its result is kept until one changes
	if (FastRadarFont == None || C.ClipX != FastRadarFontClipX || default.ConsoleFontSize != FastRadarFontSize // FAST-RADAR
		|| default.OverrideConsoleFontName != FastRadarFontOverride)                       // FAST-RADAR
	{                                                                                       // FAST-RADAR
		FastRadarFont = GetConsoleFont(C);                                                  // FAST-RADAR
		FastRadarFontClipX = C.ClipX;                                                       // FAST-RADAR
		FastRadarFontSize = default.ConsoleFontSize;                                        // FAST-RADAR
		FastRadarFontOverride = default.OverrideConsoleFontName;                            // FAST-RADAR
	}                                                                                       // FAST-RADAR
    C.Font = FastRadarFont;                                                                 // FAST-RADAR

	// PowerLink.Render, written out. Its quirks are kept: the && / || precedence in the
	// disabled-node test and Nodes[0] (not Nodes[1]) in the second Stage == 5 test.
	for ( i = 0; i < PowerLinks.Length; i++ )
	{
		Link = PowerLinks[i];                                                               // FAST-RADAR
		if (Link == None || Link.Nodes[0].Node == None || Link.Nodes[1].Node == None)       // FAST-RADAR
			continue;                                                                       // FAST-RADAR

		Stage0 = Link.Nodes[0].Stage;                                                       // FAST-RADAR
		Stage1 = Link.Nodes[1].Stage;                                                       // FAST-RADAR
		if (!bShowDisabledNodes && Stage0 == 255 || Stage1 == 255)                          // FAST-RADAR
			continue;                                                                       // FAST-RADAR

		Color0 = Link.LinkColor[Link.Nodes[0].Team];                                        // FAST-RADAR
		Color1 = Link.LinkColor[Link.Nodes[1].Team];                                        // FAST-RADAR

		if (Stage0 == 4 && Stage1 == 0)                                                     // FAST-RADAR
			LineColor = Color1;                                                             // FAST-RADAR
		else if (Stage1 == 4 && Stage0 == 0)                                                // FAST-RADAR
			LineColor = Color0;                                                             // FAST-RADAR
		else                                                                                // FAST-RADAR
		{                                                                                   // FAST-RADAR
			if (Stage0 == 2 || Stage0 == 5)                                                 // FAST-RADAR
			{                                                                               // FAST-RADAR
				Color0 = Color0 * ColorPercent;                                             // FAST-RADAR
				Color1 = Color1 * (1.0 - ColorPercent);                                     // FAST-RADAR
			}                                                                               // FAST-RADAR
			else if (Stage1 == 2 || Stage0 == 5)                                            // FAST-RADAR
			{                                                                               // FAST-RADAR
				Color0 = Color0 * (1.0 - ColorPercent);                                     // FAST-RADAR
				Color1 = Color1 * ColorPercent;                                             // FAST-RADAR
			}                                                                               // FAST-RADAR
			LineColor = Color0 + Color1;                                                    // FAST-RADAR
		}                                                                                   // FAST-RADAR

		class'HUD'.static.StaticDrawCanvasLine(C,                                          // FAST-RADAR
			Link.Nodes[0].Node.HUDLocation.X, Link.Nodes[0].Node.HUDLocation.Y,             // FAST-RADAR
			Link.Nodes[1].Node.HUDLocation.X, Link.Nodes[1].Node.HUDLocation.Y,             // FAST-RADAR
			LineColor);                                                                     // FAST-RADAR
	}

	// Values the icon and label helpers worked out for every node, once per frame. Each size
	// is the same expression the helper used, so it gives the same float.
	bHaveTeam = PawnOwnerPRI != None && PawnOwnerPRI.Team != None;                         // FAST-RADAR
	if (bHaveTeam)                                                                          // FAST-RADAR
	{                                                                                       // FAST-RADAR
		OwnTeam = PawnOwnerPRI.Team.TeamIndex;                                              // FAST-RADAR
		if (OwnTeam == 0)                                                                   // FAST-RADAR
			OtherTeam = 1;                                                                  // FAST-RADAR
		else                                                                                // FAST-RADAR
			OtherTeam = 0;                                                                  // FAST-RADAR
	}                                                                                       // FAST-RADAR
	NodeAttackSize = CoreIconSize * (2.5 + 1.5 * ColorPercent);                             // FAST-RADAR
	CoreAttackSize = (2.0 * IconScale * 16 * C.ClipX * HUDScale/1600) * (2.5 + 1.5 * ColorPercent); // FAST-RADAR
	SeveredColor = default.SeveredColorA * ColorPercent + default.SeveredColorB * (1.0 - ColorPercent); // FAST-RADAR
	AttackColor = default.AttackColorA * ColorPercent + default.AttackColorB * (1.0 - ColorPercent);   // FAST-RADAR
	Size075 = CoreIconSize * 0.75;                                                          // FAST-RADAR
	Half075 = CoreIconSize * 0.75 * 0.5;                                                    // FAST-RADAR
	Size175 = CoreIconSize * 1.75;                                                          // FAST-RADAR
	Half175 = CoreIconSize * 1.75 * 0.5;                                                    // FAST-RADAR
	Size2 = CoreIconSize * 2.0;                                                             // FAST-RADAR
	Half2 = CoreIconSize * 2.0 * 0.5;                                                       // FAST-RADAR
	Size3 = CoreIconSize * 3.0;                                                             // FAST-RADAR
	Half3 = CoreIconSize * 3.0 * 0.5;                                                       // FAST-RADAR
	LabelOffset = CoreIconSize * 1.5;                                                       // FAST-RADAR
	TensOffset = 1.5 * CoreIconSize * 1.5;                                                  // FAST-RADAR
	DigitTex = DigitsBig.DigitTexture;                                                      // FAST-RADAR
	UL = DigitsBig.TextureCoords[0].X2;                                                     // FAST-RADAR
	VL = DigitsBig.TextureCoords[0].Y2;                                                     // FAST-RADAR
	Black.A = 255;                                                                          // FAST-RADAR
	Yellow.R = 255;                                                                         // FAST-RADAR
	Yellow.G = 255;                                                                         // FAST-RADAR
	Yellow.A = 255;                                                                         // FAST-RADAR

	CurCore = Node;
	do
	{
		if (!bShowDisabledNodes && (CurCore.CoreStage == 255 || CurCore.PowerLinks.Length == 0))	//hide unused powernodes
		{
			if (PlayerOwner==none || !PlayerOwner.bDemoOwner)
			{
				CurCore = CurCore.NextCore;
				continue;
			}
		}

		C.DrawColor = LinkColor[CurCore.DefenderTeamIndex];
		HX = CurCore.HUDLocation.X;                                                         // FAST-RADAR
		HY = CurCore.HUDLocation.Y;                                                         // FAST-RADAR

		// Draw appropriate icon to represent the current state of this node (DrawAttackIcon)
	    if (CurCore.bUnderAttack || (CurCore.CoreStage == 0 && CurCore.bSevered))
	    {                                                                                   // FAST-RADAR
			if (CurCore.bFinalCore)                                                         // FAST-RADAR
				AttackIconSize = CoreAttackSize;                                            // FAST-RADAR
			else                                                                            // FAST-RADAR
				AttackIconSize = NodeAttackSize;                                            // FAST-RADAR
			HoldColor = C.DrawColor;                                                        // FAST-RADAR
			if (CurCore.bSevered && CurCore.CoreStage == 0)                                 // FAST-RADAR
				C.DrawColor = SeveredColor;                                                 // FAST-RADAR
			else                                                                            // FAST-RADAR
				C.DrawColor = AttackColor;                                                  // FAST-RADAR
			C.CurX = HX - AttackIconSize * 0.5; C.CurY = HY - AttackIconSize * 0.5; // FAST-RADAR
			C.DrawTile(Material'NewHUDIcons', AttackIconSize, AttackIconSize, 0, 64, 64, 64); // FAST-RADAR
			C.DrawColor = HoldColor;                                                        // FAST-RADAR
	    }                                                                                   // FAST-RADAR

		// PowerCoreAttackable
		bAttackable = false;                                                                // FAST-RADAR
		if (bHaveTeam)                                                                      // FAST-RADAR
		{                                                                                   // FAST-RADAR
			if (CurCore.DefenderTeamIndex != OwnTeam)                                       // FAST-RADAR
				bAttackable = CurCore.PoweredBy(OwnTeam);                                   // FAST-RADAR
			else                                                                            // FAST-RADAR
				bAttackable = CurCore.PoweredBy(OtherTeam);                                 // FAST-RADAR
		}                                                                                   // FAST-RADAR

		if (CurCore.bFinalCore)
		{                                                                                   // FAST-RADAR
			// DrawCoreIcon
			C.CurX = HX - Half3; C.CurY = HY - Half3;         // FAST-RADAR
			if (bAttackable)                                                                // FAST-RADAR
				C.DrawColor = C.DrawColor * ColorPercent + (C.DrawColor * 0.5) * (1.0 - ColorPercent); // FAST-RADAR
			C.DrawTile(Material'NewHUDIcons', Size3, Size3, 64, 0, 64, 64);                 // FAST-RADAR
		}                                                                                   // FAST-RADAR
		else
		{
			// DrawNodeIcon
			Stage = CurCore.CoreStage;                                                      // FAST-RADAR
			if (Stage == 4 || Stage == 1)                                                   // FAST-RADAR
			{                                                                               // FAST-RADAR
				if (bAttackable)                                                            // FAST-RADAR
				{                                                                           // FAST-RADAR
					C.CurX = HX - Half075; C.CurY = HY - Half075; // FAST-RADAR
					C.DrawTile(Material'NewHUDIcons', Size075, Size075, 0, 0, 32, 32);      // FAST-RADAR
				}                                                                           // FAST-RADAR
				else                                                                        // FAST-RADAR
				{                                                                           // FAST-RADAR
					C.CurX = HX - Half175; C.CurY = HY - Half175; // FAST-RADAR
					C.DrawTile(Material'NewHUDIcons', Size175, Size175, 0, 32, 32, 32);     // FAST-RADAR
				}                                                                           // FAST-RADAR
			}                                                                               // FAST-RADAR
			else                                                                            // FAST-RADAR
			{                                                                               // FAST-RADAR
				if (Stage != 0)                                                             // FAST-RADAR
					C.DrawColor = C.DrawColor * ColorPercent + default.LinkColor[2] * (1.0 - ColorPercent); // FAST-RADAR
				if (bAttackable)                                                            // FAST-RADAR
				{                                                                           // FAST-RADAR
					C.CurX = HX - Half2; C.CurY = HY - Half2; // FAST-RADAR
					C.DrawTile(Material'NewHUDIcons', Size2, Size2, 32, 0, 32, 32);         // FAST-RADAR
				}                                                                           // FAST-RADAR
				else                                                                        // FAST-RADAR
				{                                                                           // FAST-RADAR
					C.CurX = HX - Half175; C.CurY = HY - Half175; // FAST-RADAR
					C.DrawTile(Material'NewHUDIcons', Size175, Size175, 0, 32, 32, 32);     // FAST-RADAR
				}                                                                           // FAST-RADAR
			}                                                                               // FAST-RADAR

			// DrawNodeLabel: a black 3x3 outline (all 9 tiles kept, the overlap sets how dark
			// it blends), then the yellow digit; the tens digit first for 10-99. Both digits
			// share the rows, and DrawTile only moves CurX (CurX += XL + SpaceX in
			// UCanvas::execDrawTile), so CurY is set once per row.
			Num = CurCore.NodeNum;                                                                // FAST-RADAR
			if (Num < 100)                                                                        // FAST-RADAR
			{                                                                                     // FAST-RADAR
				Y = HY - LabelOffset;                                                                // FAST-RADAR
				Ym1 = Y - 1;                                                                         // FAST-RADAR
				Yp1 = Y + 1;                                                                         // FAST-RADAR
				if (Num > 9)                                                                         // FAST-RADAR
				{                                                                                    // FAST-RADAR
					TensPlace = Num / 10;                                                               // FAST-RADAR
					Num = Num - (TensPlace * 10);                                                       // FAST-RADAR
					X = HX - TensOffset;                                                                // FAST-RADAR
					Xm1 = X - 1;                                                                        // FAST-RADAR
					Xp1 = X + 1;                                                                        // FAST-RADAR
					U = DigitsBig.TextureCoords[TensPlace].X1;                                          // FAST-RADAR
					V = DigitsBig.TextureCoords[TensPlace].Y1;                                          // FAST-RADAR
					C.DrawColor = Black;                                                                // FAST-RADAR
					C.CurY = Ym1;                                                                       // FAST-RADAR
					C.CurX = Xm1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
					C.CurX = X;   C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
					C.CurX = Xp1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
					C.CurY = Y;                                                                         // FAST-RADAR
					C.CurX = Xm1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
					C.CurX = X;   C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
					C.CurX = Xp1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
					C.CurY = Yp1;                                                                       // FAST-RADAR
					C.CurX = Xm1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
					C.CurX = X;   C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
					C.CurX = Xp1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
					C.DrawColor = Yellow;                                                               // FAST-RADAR
					C.CurY = Y;                                                                         // FAST-RADAR
					C.CurX = X;   C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);       // FAST-RADAR
				}                                                                                    // FAST-RADAR

				X = HX - LabelOffset;                                                                // FAST-RADAR
				Xm1 = X - 1;                                                                         // FAST-RADAR
				Xp1 = X + 1;                                                                         // FAST-RADAR
				U = DigitsBig.TextureCoords[Num].X1;                                                 // FAST-RADAR
				V = DigitsBig.TextureCoords[Num].Y1;                                                 // FAST-RADAR
				C.DrawColor = Black;                                                                 // FAST-RADAR
				C.CurY = Ym1;                                                                        // FAST-RADAR
				C.CurX = Xm1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
				C.CurX = X;   C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
				C.CurX = Xp1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
				C.CurY = Y;                                                                          // FAST-RADAR
				C.CurX = Xm1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
				C.CurX = X;   C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
				C.CurX = Xp1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
				C.CurY = Yp1;                                                                        // FAST-RADAR
				C.CurX = Xm1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
				C.CurX = X;   C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
				C.CurX = Xp1; C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
				C.DrawColor = Yellow;                                                                // FAST-RADAR
				C.CurY = Y;                                                                          // FAST-RADAR
				C.CurX = X;   C.DrawTile(DigitTex, CoreIconSize, CoreIconSize, U, V, UL, VL);        // FAST-RADAR
			}                                                                                     // FAST-RADAR
		}

		CurCore = CurCore.NextCore;

	} until ( CurCore == None || CurCore == Node );

    // Draw PlayerIcon
    if (PawnOwner != None)
    	A = PawnOwner;
    else if (PlayerOwner.IsInState('Spectating'))
        A = PlayerOwner;
    else if (PlayerOwner.Pawn != None)
    	A = PlayerOwner.Pawn;

    if (A != None)
    {
    	PlayerIcon = FinalBlend'CurrentPlayerIconFinal';
    	TexRotator(PlayerIcon.Material).Rotation.Yaw = -A.Rotation.Yaw - 16384;
        HUDLocation = A.Location - MapCenter;
        HUDLocation.Z = 0;
    	if (HUDLocation.X < (RadarRange * 0.95) && HUDLocation.Y < (RadarRange * 0.95))
    	{
        	C.CurX = CenterPosX + HUDLocation.X * MapScale - PlayerIconSize * 0.5;          // FAST-RADAR
        	C.CurY = CenterPosY + HUDLocation.Y * MapScale - PlayerIconSize * 0.5;          // FAST-RADAR

            C.DrawColor.R = 40;                                                             // FAST-RADAR
            C.DrawColor.G = 255;                                                            // FAST-RADAR
            C.DrawColor.B = 40;                                                             // FAST-RADAR
            C.DrawColor.A = 255;                                                            // FAST-RADAR
            C.DrawTile(PlayerIcon, PlayerIconSize, PlayerIconSize, 0, 0, 64, 64);
        }
    }

    if(!bIsTab)
    {
        UTComp_DrawRadarMapPawns(C, CenterPosX, CenterPosY, RadarWidth, RadarRange, RadarTrans, HUDScale, IconScale);
    }

    // Draw Border
    C.DrawColor.R = 200;                                                                    // FAST-RADAR
    C.DrawColor.G = 200;                                                                    // FAST-RADAR
    C.DrawColor.B = 200;                                                                    // FAST-RADAR
    C.DrawColor.A = 255;                                                                    // FAST-RADAR
	C.CurX = CenterPosX - RadarWidth;                                                       // FAST-RADAR
	C.CurY = CenterPosY - RadarWidth;                                                       // FAST-RADAR
	C.DrawTile(BorderMat,
               RadarWidth * 2.0,
               RadarWidth * 2.0,
               0,
               0,
               256,
               256);

    if(bIsTab)
        DrawRadarMapVehicles(C, CenterPosX, CenterPosY, RadarWidth, bShowDisabledNodes);

    C.ColorModulate = SavedModulation;
}                                                                                           // FAST-RADAR


simulated function Actor LocateSpawnArea(float PosX, float PosY, float RadarWidth)
{
	local float WorldToMapScaleFactor, Distance, LowestDistance;
	local vector WorldLocation, DistanceVector;
	local ONSPowerCore Core;
	local int i;
	local actor BestSpawnArea;

	if (Node == none)
		return None;

	WorldToMapScaleFactor = RadarRange / RadarWidth;

	WorldLocation.X = PosX * WorldToMapScaleFactor;
	WorldLocation.Y = PosY * WorldToMapScaleFactor;

	LowestDistance = 2500.0;


	// Search for nearest powercore
	Core = Node;

	do
	{
		DistanceVector = Core.Location - WorldLocation;
		DistanceVector.Z = 0;
		Distance = VSize(DistanceVector);

		if (Distance < LowestDistance)
		{
			BestSpawnArea = Core;
			LowestDistance = Distance;
		}

		Core = Core.NextCore;
	} until (Core == None || Core == Node);


	// If the lowest distance hasn't changed then set it to a half of the original size so that vehicle factory selection area is smaller
	LowestDistance = 1250;

	if (OPPRI == none && PlayerOwner != none && PlayerOwner.PlayerReplicationInfo != none && UTComp_ONSPlayerReplicationInfo(PlayerOwner.PlayerReplicationInfo) != none)
		OPPRI = UTComp_ONSPlayerReplicationInfo(PlayerOwner.PlayerReplicationInfo);

    if(OPPRI != None)
    {
        // See if there is a vehiclespawn even closer-by (note: this will also account for team-based selections)
        for (i=0; i<OPPRI.ClientVSpawnList.Length; i++)
        {
            if (OPPRI.ClientVSpawnList[i].CurFactoryTeam == PlayerOwner.GetTeamNum() && OPPRI.ClientVSpawnList[i].bSpawned)
            {
                DistanceVector = OPPRI.ClientVSpawnList[i].Factory.Location - WorldLocation;
                DistanceVector.Z = 0;
                Distance = VSize(DistanceVector);

                if (Distance < LowestDistance)
                {
                    BestSpawnArea = OPPRI.ClientVSpawnList[i].Factory;
                    LowestDistance = Distance;
                }
            }
        }
    }

	return BestSpawnArea;
}

simulated function DrawHudPassC(Canvas C)
{
  Super.DrawHudPassC(C);
  DrawTeamRadar(C);
}

simulated function ShowTeamScorePassC(Canvas C)
{
    local float RWidth, CRadarPosX, CRadarPosY;

    if (Level.bShowRadarMap && !bMapDisabled)
    {
        RWidth = 0.5 * RadarScale * HUDScale * C.ClipX;
        CRadarPosX = (RadarPosX * C.ClipX) - RWidth;
        CRadarPosY = (RadarPosY * C.ClipY) + RWidth;
        if (BS_xPlayer(PlayerOwner) != None && BS_xPlayer(PlayerOwner).RepInfo != None && BS_xPlayer(PlayerOwner).RepInfo.bFastRadarMap) // FAST-RADAR
            UTComp_DrawRadarMapFast(C, CRadarPosX, CRadarPosY, RWidth, false, false); // FAST-RADAR
        else                                                                // FAST-RADAR
            UTComp_DrawRadarMap(C, CRadarPosX, CRadarPosY, RWidth, false, false);
    }
}

simulated function DrawSpectatingHud (Canvas C)
{
	Super.DrawSpectatingHud(C);
    DrawDamageIndicators(C);
}

defaultproperties
{
    RadarVehicleData(0)=(Name="Minotaur",RadarColor=(R=255,G=255,B=255,A=255))
    RadarVehicleData(1)=(Name="Omnitaur",RadarColor=(R=255,G=255,B=255,A=255))
    RadarVehicleData(2)=(Name="Badgertaur",RadarColor=(R=255,G=255,B=255,A=255))
    RadarVehicleData(3)=(Name="ONSHoverTank",RadarColor=(R=128,G=0,B=128,A=255))
    RadarVehicleData(4)=(Name="ONSHoverBike",RadarColor=(R=0,G=128,B=0,A=255))
    RadarVehicleData(5)=(Name="ONSAttackCraft",RadarColor=(R=128,G=128,B=0,A=255))
    RadarVehicleData(6)=(Name="ONSDualAttackCraft",RadarColor=(R=128,G=128,B=0,A=255))
    RadarVehicleData(7)=(Name="ONSPRV",RadarColor=(R=0,G=128,B=128,A=255))
    RadarVehicleData(8)=(Name="ONSRV",RadarColor=(R=0,G=32,B=32,A=255))
    RadarBorderMat=Texture'ONSInterface-TX.MapBorderTEX'

    HUDCenterRadarBG=(WidgetTexture=Texture'WSUTComp.Textures.bigcircle',RenderStyle=STY_Alpha,TextureCoords=(X1=255,Y2=255),TextureScale=0.800000,DrawPivot=DP_MiddleMiddle,PosX=0.500000,PosY=0.500000,ScaleMode=SM_Right,Scale=1.000000,Tints[0]=(B=255,G=255,R=255,A=255),Tints[1]=(B=255,G=255,R=255,A=255))
    HUDCurrentMutantColor=(B=128,R=255,A=255)
    HUDAboveMutantColor=(B=255,A=255)
    HUDLevelMutantColor=(B=255,G=255,R=255,A=255)
    HUDBelowMutantColor=(R=255,A=255)
    HUDLevelRampRegion=500.000000
    HUDBigDotSize=0.018750
    HUDSmallDotSize=0.011250
    HUDXCen=0.500000
    HUDXRad=0.150000
    HUDYCen=0.500000
    HUDYRad=0.200000
    HudzaxisTex=Texture'WSUTComp.textures.Hudzaxis'
}
