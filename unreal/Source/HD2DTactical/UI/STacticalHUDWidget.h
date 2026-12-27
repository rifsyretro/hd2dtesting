#pragma once

#include "CoreMinimal.h"
#include "Widgets/SCompoundWidget.h"

class ATacticalGameMode;
class UTexture2D;

class STacticalHUDWidget : public SCompoundWidget
{
public:
	SLATE_BEGIN_ARGS(STacticalHUDWidget) {}
		SLATE_ARGUMENT(ATacticalGameMode*, GameMode)
	SLATE_END_ARGS()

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

	TSharedPtr<class SVerticalBox> RosterList;
	TSharedPtr<class SVerticalBox> WeaponList;
	TSharedPtr<class SVerticalBox> SkillList;
	TSharedPtr<class SVerticalBox> LogList;
	TSharedPtr<class STextBlock> StatusLabel;
	TSharedPtr<class STextBlock> InspectorLabel;
	TSharedPtr<class SImage> PortraitImage;
	TSharedPtr<FSlateBrush> PortraitBrush;
	TObjectPtr<UTexture2D> PortraitTexture;
};
