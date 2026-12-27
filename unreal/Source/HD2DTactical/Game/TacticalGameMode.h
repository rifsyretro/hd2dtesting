#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "TacticalGameMode.generated.h"

class ATacticalCameraPawn;
class ATacticalGridActor;
class ATacticalUnitActor;
class STacticalHUDWidget;
class UD5DataSubsystem;
namespace hd2d { class TacticalBattle; }

UCLASS()
class HD2DTACTICAL_API ATacticalGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	ATacticalGameMode();
	virtual ~ATacticalGameMode() override;

	virtual void BeginPlay() override;
	virtual void EndPlay(const EEndPlayReason::Type EndPlayReason) override;
	virtual void Tick(float DeltaSeconds) override;

	ATacticalGridActor* GetGrid() const { return Grid; }
	hd2d::TacticalBattle* GetBattle() const;
	UD5DataSubsystem* GetData() const;

	void HandleHover(FIntPoint Tile);
	void HandleClick(FIntPoint Tile);
	void HandleCancel();
	void SetHudStatus(const FString& Text);

	void RequestSpawnMode();
	void RequestSampleSquad();
	void RequestClearUnits();
	void RequestAction(const FString& Action);
	void RequestEndTurn();
	void RequestSelectClass(const FString& ClassId);
	void RequestTier(int32 Tier);
	void RequestTeam(int32 Team);
	void RequestEquipWeapon(const FString& WeaponId);
	void RequestSkill(const FString& SkillId);
	void RefreshWorldFromBattle();

	FString SelectedClassId = TEXT("warrior");
	int32 SelectedTier = 1;
	int32 SelectedTeam = 0;
	bool bSpawnMode = true;
	FString SelectedSkillId;
	FString StatusText;

private:
	void SpawnArenaActors();
	void SpawnLighting();
	void EnsureHud();
	void SyncUnits();
	void RefreshHighlights();

	UPROPERTY()
	TObjectPtr<ATacticalGridActor> Grid;

	UPROPERTY()
	TObjectPtr<ATacticalCameraPawn> CameraPawn;

	UPROPERTY()
	TMap<FString, TObjectPtr<ATacticalUnitActor>> UnitActors;

	TSharedPtr<STacticalHUDWidget> HudWidget;
	FIntPoint HoverTile = FIntPoint(-1, -1);
};
