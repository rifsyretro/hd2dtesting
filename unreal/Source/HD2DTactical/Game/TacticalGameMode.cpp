#include "TacticalGameMode.h"

#include "D5DataSubsystem.h"
#include "D5Database.h"
#include "HD2DConvert.h"
#include "TacticalBattle.h"
#include "HD2DTactical.h"
#include "STacticalHUDWidget.h"
#include "TacticalCameraPawn.h"
#include "TacticalGridActor.h"
#include "TacticalPlayerController.h"
#include "TacticalUnitActor.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/SkyLightComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/Engine.h"
#include "Engine/GameInstance.h"
#include "Engine/GameViewportClient.h"
#include "Engine/SkyLight.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "Widgets/DeclarativeSyntaxSupport.h"

ATacticalGameMode::ATacticalGameMode()
{
	PrimaryActorTick.bCanEverTick = true;
	DefaultPawnClass = ATacticalCameraPawn::StaticClass();
	PlayerControllerClass = ATacticalPlayerController::StaticClass();
}

ATacticalGameMode::~ATacticalGameMode() = default;

UD5DataSubsystem* ATacticalGameMode::GetData() const
{
	if (UGameInstance* GI = GetGameInstance())
	{
		return GI->GetSubsystem<UD5DataSubsystem>();
	}
	return nullptr;
}

hd2d::TacticalBattle* ATacticalGameMode::GetBattle() const
{
	if (UD5DataSubsystem* Data = GetData())
	{
		Data->EnsureBattle();
		return Data->GetBattle();
	}
	return nullptr;
}

void ATacticalGameMode::BeginPlay()
{
	Super::BeginPlay();
	SpawnLighting();
	SpawnArenaActors();
	EnsureHud();
	if (hd2d::TacticalBattle* Battle = GetBattle())
	{
		Battle->spawn_sample_squad();
	}
	RefreshWorldFromBattle();
	SetHudStatus(TEXT("Spawn mode: choose a class and click an open tile. WASD pan, Q/E rotate, wheel zoom."));
}

void ATacticalGameMode::EndPlay(const EEndPlayReason::Type EndPlayReason)
{
	if (HudWidget.IsValid() && GEngine && GEngine->GameViewport)
	{
		GEngine->GameViewport->RemoveViewportWidgetContent(HudWidget.ToSharedRef());
	}
	HudWidget.Reset();
	Super::EndPlay(EndPlayReason);
}

void ATacticalGameMode::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
}

void ATacticalGameMode::SpawnLighting()
{
	UWorld* World = GetWorld();
	if (!World)
	{
		return;
	}
	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;

	ADirectionalLight* Sun = World->SpawnActor<ADirectionalLight>(FVector(0.f, 0.f, 800.f), FRotator(-42.f, 35.f, 0.f), Params);
	if (Sun && Sun->GetComponent())
	{
		Sun->GetComponent()->SetIntensity(8.f);
		Sun->GetComponent()->SetLightColor(FLinearColor(1.f, 0.92f, 0.78f));
		Sun->GetComponent()->SetCastShadows(true);
	}

	ASkyLight* Sky = World->SpawnActor<ASkyLight>(FVector::ZeroVector, FRotator::ZeroRotator, Params);
	if (Sky && Sky->GetLightComponent())
	{
		Sky->GetLightComponent()->SetIntensity(1.4f);
		Sky->GetLightComponent()->SetLightColor(FLinearColor(0.72f, 0.62f, 0.55f));
		Sky->GetLightComponent()->bRealTimeCapture = false;
	}
}

void ATacticalGameMode::SpawnArenaActors()
{
	UWorld* World = GetWorld();
	if (!World)
	{
		return;
	}
	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
	Grid = World->SpawnActor<ATacticalGridActor>(FVector::ZeroVector, FRotator::ZeroRotator, Params);

	CameraPawn = Cast<ATacticalCameraPawn>(UGameplayStatics::GetPlayerPawn(this, 0));
	if (!CameraPawn)
	{
		CameraPawn = World->SpawnActor<ATacticalCameraPawn>(FVector::ZeroVector, FRotator::ZeroRotator, Params);
		if (APlayerController* PC = UGameplayStatics::GetPlayerController(this, 0))
		{
			PC->Possess(CameraPawn);
		}
	}
	if (CameraPawn)
	{
		CameraPawn->OnYawChanged.AddLambda([this](int32 Steps)
		{
			for (auto& Pair : UnitActors)
			{
				if (Pair.Value)
				{
					Pair.Value->SetCameraYawSteps(Steps);
				}
			}
		});
	}
}

void ATacticalGameMode::EnsureHud()
{
	if (!GEngine || !GEngine->GameViewport)
	{
		return;
	}
	HudWidget = SNew(STacticalHUDWidget).GameMode(this);
	GEngine->GameViewport->AddViewportWidgetContent(HudWidget.ToSharedRef(), 10);
}

namespace
{
	TArray<FIntPoint> ToPoints(const std::vector<hd2d::GridPos>& Tiles)
	{
		TArray<FIntPoint> Out;
		for (const hd2d::GridPos& P : Tiles)
		{
			Out.Add(FIntPoint(P.x, P.y));
		}
		return Out;
	}
}

void ATacticalGameMode::SyncUnits()
{
	hd2d::TacticalBattle* Battle = GetBattle();
	if (!Battle || !Grid || !GetWorld())
	{
		return;
	}
	TSet<FString> AliveIds;
	for (const auto& Pair : Battle->units())
	{
		const hd2d::UnitState& Unit = Pair.second;
		const FString Id = HD2DToFString(Unit.id);
		AliveIds.Add(Id);
		ATacticalUnitActor* Actor = UnitActors.FindRef(Id);
		if (!Actor)
		{
			FActorSpawnParameters Params;
			Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
			Actor = GetWorld()->SpawnActor<ATacticalUnitActor>(Grid->StandLocation(FIntPoint(Unit.pos.x, Unit.pos.y)), FRotator::ZeroRotator, Params);
			if (Actor)
			{
				Actor->SetupFromUnit(Unit);
				if (CameraPawn)
				{
					Actor->SetCameraYawSteps(CameraPawn->GetYawSteps());
				}
				UnitActors.Add(Id, Actor);
			}
		}
		if (Actor)
		{
			Actor->SyncFromUnit(Unit, Grid->StandLocation(FIntPoint(Unit.pos.x, Unit.pos.y)));
			Actor->SetSelected(HD2DToStd(Id) == Battle->selected_id());
		}
	}
	TArray<FString> ToRemove;
	for (auto& Pair : UnitActors)
	{
		if (!AliveIds.Contains(Pair.Key))
		{
			if (Pair.Value)
			{
				Pair.Value->Destroy();
			}
			ToRemove.Add(Pair.Key);
		}
	}
	for (const FString& Id : ToRemove)
	{
		UnitActors.Remove(Id);
	}
}

void ATacticalGameMode::RefreshHighlights()
{
	if (!Grid)
	{
		return;
	}
	Grid->ClearHighlights();
	Grid->SetCursor(HoverTile, HoverTile.X >= 0);
	hd2d::TacticalBattle* Battle = GetBattle();
	if (!Battle)
	{
		return;
	}
	const std::string Mode = Battle->mode();
	hd2d::UnitState* Selected = Battle->selected();
	if (!Selected)
	{
		return;
	}
	if (Mode == "move")
	{
		Grid->HighlightTiles(ToPoints(Battle->landing_for(Selected->id)), FLinearColor(0.25f, 0.55f, 1.f));
	}
	else if (Mode == "attack")
	{
		Grid->HighlightTiles(ToPoints(Battle->attack_tiles_for(Selected->id)), FLinearColor(1.f, 0.25f, 0.25f));
	}
	else if (Mode == "throw")
	{
		Grid->HighlightTiles(ToPoints(Battle->throw_tiles_for(Selected->id)), FLinearColor(0.85f, 0.4f, 1.f));
	}
	else if (Mode == "skill" && !SelectedSkillId.IsEmpty())
	{
		Grid->HighlightTiles(ToPoints(Battle->skill_range_for(Selected->id, HD2DToStd(SelectedSkillId))), FLinearColor(0.2f, 0.9f, 0.95f));
		if (HoverTile.X >= 0)
		{
			Grid->HighlightTiles(ToPoints(Battle->skill_aoe_for(Selected->id, HD2DToStd(SelectedSkillId), hd2d::GridPos{HoverTile.X, HoverTile.Y})), FLinearColor(1.f, 0.55f, 0.15f));
		}
	}
	else if (Mode == "lift")
	{
		TArray<FIntPoint> Adj;
		const FIntPoint P(Selected->pos.x, Selected->pos.y);
		Adj.Add(FIntPoint(P.X + 1, P.Y));
		Adj.Add(FIntPoint(P.X - 1, P.Y));
		Adj.Add(FIntPoint(P.X, P.Y + 1));
		Adj.Add(FIntPoint(P.X, P.Y - 1));
		Grid->HighlightTiles(Adj, FLinearColor(0.9f, 0.8f, 0.3f));
	}
}

void ATacticalGameMode::RefreshWorldFromBattle()
{
	if (Grid)
	{
		Grid->RebuildFromBattle(GetBattle());
	}
	SyncUnits();
	RefreshHighlights();
	if (HudWidget.IsValid())
	{
		HudWidget->Refresh();
	}
}

void ATacticalGameMode::HandleHover(FIntPoint Tile)
{
	HoverTile = Tile;
	if (Grid)
	{
		Grid->SetCursor(Tile, Tile.X >= 0);
	}
	hd2d::TacticalBattle* Battle = GetBattle();
	if (Battle && Battle->mode() == "skill")
	{
		RefreshHighlights();
	}
}

void ATacticalGameMode::HandleClick(FIntPoint Tile)
{
	if (Tile.X < 0)
	{
		return;
	}
	hd2d::TacticalBattle* Battle = GetBattle();
	if (!Battle)
	{
		return;
	}
	const hd2d::GridPos Pos{Tile.X, Tile.Y};
	if (bSpawnMode)
	{
		if (Battle->spawn(HD2DToStd(SelectedClassId), SelectedTier, SelectedTeam == 0 ? hd2d::Team::Player : hd2d::Team::Enemy, Pos))
		{
			SetHudStatus(FString::Printf(TEXT("Spawned %s"), *SelectedClassId));
			RefreshWorldFromBattle();
		}
		return;
	}

	hd2d::UnitState* Occupant = Battle->unit_at(Pos);
	hd2d::UnitState* Selected = Battle->selected();
	const std::string Mode = Battle->mode();

	if (Mode == "move" && Selected)
	{
		if (Battle->try_move(Selected->id, Pos))
		{
			RefreshWorldFromBattle();
		}
		return;
	}
	if (Mode == "attack" && Selected && Occupant)
	{
		Battle->try_attack(Selected->id, Occupant->id, 1);
		RefreshWorldFromBattle();
		return;
	}
	if (Mode == "lift" && Selected && Occupant)
	{
		Battle->try_lift(Selected->id, Occupant->id);
		RefreshWorldFromBattle();
		return;
	}
	if (Mode == "throw" && Selected)
	{
		Battle->try_throw(Selected->id, Pos);
		RefreshWorldFromBattle();
		return;
	}
	if (Mode == "skill" && Selected && !SelectedSkillId.IsEmpty())
	{
		Battle->try_skill(Selected->id, HD2DToStd(SelectedSkillId), Pos, 1);
		RefreshWorldFromBattle();
		return;
	}

	if (Occupant)
	{
		Battle->select(Occupant->id);
		Battle->set_mode("idle");
		SetHudStatus(HD2DToFString(Occupant->display_name));
		RefreshWorldFromBattle();
	}
}

void ATacticalGameMode::HandleCancel()
{
	hd2d::TacticalBattle* Battle = GetBattle();
	if (!Battle)
	{
		return;
	}
	if (hd2d::UnitState* Selected = Battle->selected())
	{
		if (!Selected->lifted_id.empty())
		{
			Battle->drop_lifted(Selected->id);
		}
		else
		{
			Battle->cancel_move(Selected->id);
		}
		Battle->set_mode("idle");
	}
	bSpawnMode = false;
	RefreshWorldFromBattle();
}

void ATacticalGameMode::SetHudStatus(const FString& Text)
{
	StatusText = Text;
	if (hd2d::TacticalBattle* Battle = GetBattle())
	{
		Battle->add_log(HD2DToStd(Text));
	}
	if (HudWidget.IsValid())
	{
		HudWidget->Refresh();
	}
}

void ATacticalGameMode::RequestSpawnMode()
{
	bSpawnMode = true;
	if (hd2d::TacticalBattle* Battle = GetBattle())
	{
		Battle->set_mode("spawn");
	}
	SetHudStatus(TEXT("Spawn mode: click an open tile."));
}

void ATacticalGameMode::RequestSampleSquad()
{
	if (hd2d::TacticalBattle* Battle = GetBattle())
	{
		Battle->spawn_sample_squad();
	}
	bSpawnMode = false;
	RefreshWorldFromBattle();
}

void ATacticalGameMode::RequestClearUnits()
{
	if (hd2d::TacticalBattle* Battle = GetBattle())
	{
		Battle->clear_units();
	}
	RefreshWorldFromBattle();
}

void ATacticalGameMode::RequestAction(const FString& Action)
{
	hd2d::TacticalBattle* Battle = GetBattle();
	if (!Battle)
	{
		return;
	}
	bSpawnMode = false;
	if (Action == TEXT("cancel_move"))
	{
		HandleCancel();
		return;
	}
	if (Action == TEXT("wait"))
	{
		if (hd2d::UnitState* Selected = Battle->selected())
		{
			Battle->wait_unit(Selected->id);
		}
		RefreshWorldFromBattle();
		return;
	}
	Battle->set_mode(HD2DToStd(Action));
	SetHudStatus(FString::Printf(TEXT("Mode: %s"), *Action));
	RefreshHighlights();
}

void ATacticalGameMode::RequestEndTurn()
{
	if (hd2d::TacticalBattle* Battle = GetBattle())
	{
		Battle->end_phase();
	}
	RefreshWorldFromBattle();
}

void ATacticalGameMode::RequestSelectClass(const FString& ClassId)
{
	SelectedClassId = ClassId;
	RequestSpawnMode();
}

void ATacticalGameMode::RequestTier(int32 Tier)
{
	SelectedTier = FMath::Clamp(Tier, 1, 6);
}

void ATacticalGameMode::RequestTeam(int32 Team)
{
	SelectedTeam = Team;
}

void ATacticalGameMode::RequestEquipWeapon(const FString& WeaponId)
{
	hd2d::TacticalBattle* Battle = GetBattle();
	if (Battle && Battle->selected())
	{
		Battle->equip_weapon(Battle->selected()->id, HD2DToStd(WeaponId));
		RefreshWorldFromBattle();
	}
}

void ATacticalGameMode::RequestSkill(const FString& SkillId)
{
	SelectedSkillId = SkillId;
	RequestAction(TEXT("skill"));
}
