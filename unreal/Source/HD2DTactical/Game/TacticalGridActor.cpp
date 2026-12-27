#include "TacticalGridActor.h"

#include "HD2DConvert.h"
#include "TacticalBattle.h"
#include "CollisionQueryParams.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/EngineTypes.h"
#include "Engine/HitResult.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "UObject/ConstructorHelpers.h"

ATacticalGridActor::ATacticalGridActor()
{
	PrimaryActorTick.bCanEverTick = false;
	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeFinder(TEXT("/Engine/BasicShapes/Cube.Cube"));
	if (CubeFinder.Succeeded())
	{
		CubeMesh = CubeFinder.Object;
	}
	static ConstructorHelpers::FObjectFinder<UMaterialInterface> MatFinder(TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	if (MatFinder.Succeeded())
	{
		BaseMaterial = MatFinder.Object;
	}
}

void ATacticalGridActor::BeginPlay()
{
	Super::BeginPlay();
}

UMaterialInstanceDynamic* ATacticalGridActor::MakeColorMaterial(const FLinearColor& Color)
{
	if (!BaseMaterial)
	{
		return nullptr;
	}
	UMaterialInstanceDynamic* MID = UMaterialInstanceDynamic::Create(BaseMaterial, this);
	MID->SetVectorParameterValue(TEXT("Color"), Color);
	return MID;
}

UInstancedStaticMeshComponent* ATacticalGridActor::MakeISM(const FName& Name, UMaterialInstanceDynamic* Material, bool bCollision)
{
	UInstancedStaticMeshComponent* ISM = NewObject<UInstancedStaticMeshComponent>(this, Name);
	ISM->SetupAttachment(Root);
	ISM->SetStaticMesh(CubeMesh);
	ISM->SetMaterial(0, Material);
	ISM->SetCollisionEnabled(bCollision ? ECollisionEnabled::QueryOnly : ECollisionEnabled::NoCollision);
	ISM->SetCollisionResponseToAllChannels(ECR_Ignore);
	ISM->SetCollisionResponseToChannel(ECC_Visibility, bCollision ? ECR_Block : ECR_Ignore);
	ISM->SetCastShadow(bCollision);
	ISM->RegisterComponent();
	return ISM;
}

FVector ATacticalGridActor::GridToWorld(FIntPoint Pos) const
{
	const float Ox = -16.f * TileSize * 0.5f + TileSize * 0.5f;
	const float Oy = -16.f * TileSize * 0.5f + TileSize * 0.5f;
	return FVector(Ox + Pos.X * TileSize, Oy + Pos.Y * TileSize, 0.f);
}

float ATacticalGridActor::TileTop(FIntPoint Pos) const
{
	const int32 Elev = Elevations.FindRef(Pos);
	return 18.f + static_cast<float>(Elev) * ElevScale;
}

FVector ATacticalGridActor::StandLocation(FIntPoint Pos) const
{
	return GridToWorld(Pos) + FVector(0.f, 0.f, TileTop(Pos));
}

bool ATacticalGridActor::WorldToGrid(const FVector& World, FIntPoint& OutPos) const
{
	const float Ox = -16.f * TileSize * 0.5f + TileSize * 0.5f;
	const float Oy = -16.f * TileSize * 0.5f + TileSize * 0.5f;
	const int32 X = FMath::RoundToInt((World.X - Ox) / TileSize);
	const int32 Y = FMath::RoundToInt((World.Y - Oy) / TileSize);
	if (X < 0 || Y < 0 || X >= 16 || Y >= 16)
	{
		return false;
	}
	OutPos = FIntPoint(X, Y);
	return true;
}

FIntPoint ATacticalGridActor::TraceTile(const FVector& Start, const FVector& End) const
{
	FHitResult Hit;
	FCollisionQueryParams Params(SCENE_QUERY_STAT(HD2DTileTrace), true, this);
	if (GetWorld() && GetWorld()->LineTraceSingleByChannel(Hit, Start, End, ECC_Visibility, Params))
	{
		FIntPoint Pos;
		if (WorldToGrid(Hit.ImpactPoint, Pos))
		{
			return Pos;
		}
	}
	return FIntPoint(-1, -1);
}

void ATacticalGridActor::AddTileInstance(UInstancedStaticMeshComponent* ISM, FIntPoint Pos)
{
	const float Height = TileTop(Pos);
	const FVector Loc = GridToWorld(Pos) + FVector(0.f, 0.f, Height * 0.5f);
	const FVector Scale(0.96f, 0.96f, Height / 100.f);
	ISM->AddInstance(FTransform(FRotator::ZeroRotator, Loc, Scale), true);
}

UMaterialInstanceDynamic* ATacticalGridActor::MaterialFor(FIntPoint Pos, int32 Elev, hd2d::TacticalBattle* Battle) const
{
	ATacticalGridActor* MutableThis = const_cast<ATacticalGridActor*>(this);
	if (Battle)
	{
		if (Pos.X == Battle->grid().base_panel().x && Pos.Y == Battle->grid().base_panel().y)
		{
			return MutableThis->MakeColorMaterial(FLinearColor(0.25f, 0.55f, 0.85f));
		}
		for (const hd2d::GeoPanel& Panel : Battle->grid().geo_panels())
		{
			if (Panel.pos.x == Pos.X && Panel.pos.y == Pos.Y)
			{
				if (Panel.color == "red")
				{
					return MutableThis->MakeColorMaterial(FLinearColor(0.85f, 0.28f, 0.28f));
				}
				if (Panel.color == "blue")
				{
					return MutableThis->MakeColorMaterial(FLinearColor(0.28f, 0.45f, 0.90f));
				}
				return MutableThis->MakeColorMaterial(FLinearColor(0.35f, 0.75f, 0.40f));
			}
		}
	}
	if (Elev >= 40)
	{
		return MutableThis->MakeColorMaterial(FLinearColor(0.62f, 0.58f, 0.70f));
	}
	if (Elev >= 28)
	{
		return MutableThis->MakeColorMaterial(FLinearColor(0.48f, 0.42f, 0.50f));
	}
	if (Elev >= 16)
	{
		return MutableThis->MakeColorMaterial(FLinearColor(0.55f, 0.48f, 0.36f));
	}
	if (Elev > 0)
	{
		return MutableThis->MakeColorMaterial(FLinearColor(0.50f, 0.52f, 0.38f));
	}
	return MutableThis->MakeColorMaterial(FLinearColor(0.42f, 0.55f, 0.32f));
}

void ATacticalGridActor::RebuildFromBattle(hd2d::TacticalBattle* Battle)
{
	BattlePtr = Battle;
	for (UInstancedStaticMeshComponent* ISM : TerrainISMs)
	{
		if (ISM)
		{
			ISM->DestroyComponent();
		}
	}
	TerrainISMs.Reset();
	for (UStaticMeshComponent* Symbol : GeoSymbols)
	{
		if (Symbol)
		{
			Symbol->DestroyComponent();
		}
	}
	GeoSymbols.Reset();
	if (HighlightISM)
	{
		HighlightISM->DestroyComponent();
		HighlightISM = nullptr;
	}
	if (CursorISM)
	{
		CursorISM->DestroyComponent();
		CursorISM = nullptr;
	}

	Elevations.Reset();
	if (!Battle)
	{
		return;
	}

	TMap<UMaterialInstanceDynamic*, UInstancedStaticMeshComponent*> Buckets;
	for (int32 Y = 0; Y < 16; ++Y)
	{
		for (int32 X = 0; X < 16; ++X)
		{
			const FIntPoint Pos(X, Y);
			const int32 Elev = Battle->grid().elevation_at(hd2d::GridPos{X, Y});
			Elevations.Add(Pos, Elev);
			UMaterialInstanceDynamic* Mat = MaterialFor(Pos, Elev, Battle);
			UInstancedStaticMeshComponent** Found = Buckets.Find(Mat);
			UInstancedStaticMeshComponent* ISM = Found ? *Found : nullptr;
			if (!ISM)
			{
				ISM = MakeISM(*FString::Printf(TEXT("Terrain_%d"), TerrainISMs.Num()), Mat, true);
				TerrainISMs.Add(ISM);
				Buckets.Add(Mat, ISM);
			}
			AddTileInstance(ISM, Pos);
		}
	}

	HighlightISM = MakeISM(TEXT("Highlights"), MakeColorMaterial(FLinearColor(0.25f, 0.55f, 1.f)), false);
	CursorISM = MakeISM(TEXT("Cursor"), MakeColorMaterial(FLinearColor(1.f, 0.92f, 0.2f)), false);

	TSet<FString> Placed;
	int32 SymbolIndex = 0;
	for (const hd2d::GeoPanel& Panel : Battle->grid().geo_panels())
	{
		const FString Color = HD2DToFString(Panel.color);
		if (Placed.Contains(Color))
		{
			continue;
		}
		Placed.Add(Color);
		UStaticMeshComponent* Symbol = NewObject<UStaticMeshComponent>(this, *FString::Printf(TEXT("GeoSymbol_%d"), SymbolIndex++));
		Symbol->SetupAttachment(Root);
		Symbol->SetStaticMesh(CubeMesh);
		Symbol->SetMaterial(0, Panel.color == "red"
			? MakeColorMaterial(FLinearColor(0.95f, 0.2f, 0.2f))
			: MakeColorMaterial(FLinearColor(0.2f, 0.4f, 0.95f)));
		const FIntPoint Pos(Panel.pos.x, Panel.pos.y);
		Symbol->SetWorldLocation(StandLocation(Pos) + FVector(0.f, 0.f, 40.f));
		Symbol->SetWorldScale3D(FVector(0.28f, 0.28f, 0.55f));
		Symbol->SetCollisionEnabled(ECollisionEnabled::NoCollision);
		Symbol->RegisterComponent();
		GeoSymbols.Add(Symbol);
	}
}

void ATacticalGridActor::ClearHighlights()
{
	if (HighlightISM)
	{
		HighlightISM->ClearInstances();
	}
}

void ATacticalGridActor::HighlightTiles(const TArray<FIntPoint>& Tiles, const FLinearColor& Color)
{
	if (!HighlightISM)
	{
		return;
	}
	if (UMaterialInstanceDynamic* MID = Cast<UMaterialInstanceDynamic>(HighlightISM->GetMaterial(0)))
	{
		MID->SetVectorParameterValue(TEXT("Color"), Color);
	}
	HighlightISM->ClearInstances();
	for (const FIntPoint& Pos : Tiles)
	{
		const float Top = TileTop(Pos);
		const FVector Loc = GridToWorld(Pos) + FVector(0.f, 0.f, Top + 3.f);
		HighlightISM->AddInstance(FTransform(FRotator::ZeroRotator, Loc, FVector(0.88f, 0.88f, 0.04f)), true);
	}
}

void ATacticalGridActor::SetCursor(FIntPoint Tile, bool bVisible)
{
	if (!CursorISM)
	{
		return;
	}
	CursorISM->ClearInstances();
	if (!bVisible || Tile.X < 0)
	{
		return;
	}
	const float Top = TileTop(Tile);
	const FVector Loc = GridToWorld(Tile) + FVector(0.f, 0.f, Top + 6.f);
	CursorISM->AddInstance(FTransform(FRotator::ZeroRotator, Loc, FVector(0.98f, 0.98f, 0.05f)), true);
}
