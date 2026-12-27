#pragma once

#include "CoreMinimal.h"
#include "Styling/SlateBrush.h"
#include "Widgets/SCompoundWidget.h"

class ATacticalGameMode;
class SImage;
class STextBlock;
class SVerticalBox;
class UTexture2D;

class STacticalHUDWidget : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(STacticalHUDWidget) {}
		SLATE_ARGUMENT(ATacticalGameMode*, GameMode)
	SLATE_END_ARGS()

	STacticalHUDWidget();
	virtual ~STacticalHUDWidget() override;

	void Construct(const FArguments& InArgs);
	void Refresh();

private:
	TSharedRef<SWidget> BuildRoster();
	TSharedRef<SWidget> BuildInspector();
	TSharedRef<SWidget> BuildActionBar();
	void RebuildLists();

	ATacticalGameMode* GameMode = nullptr;
	FString CategoryFilter = TEXT("all");
	FString SearchText;
	FString WeaponSearch;
	FString WeaponTypeFilter = TEXT("all");

	TSharedPtr<SVerticalBox> RosterList;
	TSharedPtr<SVerticalBox> WeaponList;
	TSharedPtr<SVerticalBox> SkillList;
	TSharedPtr<SVerticalBox> LogList;
	TSharedPtr<STextBlock> StatusLabel;
	TSharedPtr<STextBlock> InspectorLabel;
	TSharedPtr<SImage> PortraitImage;
	TSharedPtr<FSlateBrush> PortraitBrush;
	TObjectPtr<UTexture2D> PortraitTexture;
};
