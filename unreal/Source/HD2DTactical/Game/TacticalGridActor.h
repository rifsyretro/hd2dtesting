#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "TacticalGridActor.generated.h"

namespace hd2d
{
	class TacticalBattle;
}

class UInstancedStaticMeshComponent;
class UMaterialInstanceDynamic;
class UMaterialInterface;
class USceneComponent;
class UStaticMesh;
class UStaticMeshComponent;

UCLASS()
class HD2DTACTICAL_API ATacticalGridActor : public AActor
{
	GENERATED_BODY()

public:
	ATacticalGridActor();

	virtual void BeginPlay() override;

	void RebuildFromBattle(hd2d::TacticalBattle* Battle);
	void ClearHighlights();
	void HighlightTiles(const TArray<FIntPoint>& Tiles, const FLinearColor& Color);
	void SetCursor(FIntPoint Tile, bool bVisible);

	FVector GridToWorld(FIntPoint Pos) const;
	FVector StandLocation(FIntPoint Pos) const;
	float TileTop(FIntPoint Pos) const;
	bool WorldToGrid(const FVector& World, FIntPoint& OutPos) const;
	FIntPoint TraceTile(const FVector& Start, const FVector& End) const;

	static constexpr float TileSize = 100.f;
	static constexpr float ElevScale = 4.5f;

private:
	UInstancedStaticMeshComponent* MakeISM(const FName& Name, UMaterialInstanceDynamic* Material, bool bCollision);
	UMaterialInstanceDynamic* MakeColorMaterial(const FLinearColor& Color);
	void AddTileInstance(UInstancedStaticMeshComponent* ISM, FIntPoint Pos);
	UMaterialInstanceDynamic* MaterialFor(FIntPoint Pos, int32 Elev, hd2d::TacticalBattle* Battle) const;

	UPROPERTY()
	TObjectPtr<USceneComponent> Root;

	UPROPERTY()
	TArray<TObjectPtr<UInstancedStaticMeshComponent>> TerrainISMs;

	UPROPERTY()
	TObjectPtr<UInstancedStaticMeshComponent> HighlightISM;

	UPROPERTY()
	TObjectPtr<UInstancedStaticMeshComponent> CursorISM;

	UPROPERTY()
	TArray<TObjectPtr<UStaticMeshComponent>> GeoSymbols;

	UPROPERTY()
	TObjectPtr<UStaticMesh> CubeMesh;

	UPROPERTY()
	TObjectPtr<UMaterialInterface> BaseMaterial;

	TMap<FIntPoint, int32> Elevations;
	hd2d::TacticalBattle* BattlePtr = nullptr;
};
