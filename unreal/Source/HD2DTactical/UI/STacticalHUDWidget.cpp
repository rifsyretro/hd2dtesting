#include "STacticalHUDWidget.h"

#include "D5DataSubsystem.h"
#include "D5Database.h"
#include "HD2DConvert.h"
#include "TacticalBattle.h"
#include "SpriteTextureLoader.h"
#include "TacticalGameMode.h"
#include "Engine/Texture2D.h"
#include "Input/Reply.h"
#include "Styling/CoreStyle.h"
#include "Styling/SlateBrush.h"
#include "Styling/SlateColor.h"
#include "Widgets/Images/SImage.h"
#include "Widgets/Input/SButton.h"
#include "Widgets/Input/SEditableTextBox.h"
#include "Widgets/Layout/SBorder.h"
#include "Widgets/Layout/SBox.h"
#include "Widgets/Layout/SScrollBox.h"
#include "Widgets/SBoxPanel.h"
#include "Widgets/SOverlay.h"
#include "Widgets/Text/STextBlock.h"

#define LOCTEXT_NAMESPACE "STacticalHUDWidget"

namespace
{
	FSlateColor PanelBg() { return FSlateColor(FLinearColor(0.05f, 0.06f, 0.09f, 0.88f)); }

	TSharedRef<SButton> MakeButton(const FText& Label, FOnClicked OnClicked)
	{
		return SNew(SButton)
			.OnClicked(OnClicked)
			.ContentPadding(FMargin(8.f, 4.f))
			[
				SNew(STextBlock).Text(Label)
			];
	}
}

STacticalHUDWidget::STacticalHUDWidget() = default;
STacticalHUDWidget::~STacticalHUDWidget() = default;

void STacticalHUDWidget::Construct(const FArguments& InArgs)
{
	GameMode = InArgs._GameMode;

	ChildSlot
	[
		SNew(SOverlay)
		.Visibility(EVisibility::SelfHitTestInvisible)
		+ SOverlay::Slot()
		.HAlign(HAlign_Left)
		.VAlign(VAlign_Fill)
		.Padding(12.f)
		[
			SNew(SBox).WidthOverride(340.f)
			[
				SNew(SBorder).BorderBackgroundColor(PanelBg()).Padding(8.f)
				[
					BuildRoster()
				]
			]
		]
		+ SOverlay::Slot()
		.HAlign(HAlign_Right)
		.VAlign(VAlign_Fill)
		.Padding(12.f)
		[
			SNew(SBox).WidthOverride(380.f)
			[
				SNew(SBorder).BorderBackgroundColor(PanelBg()).Padding(8.f)
				[
					BuildInspector()
				]
			]
		]
		+ SOverlay::Slot()
		.HAlign(HAlign_Center)
		.VAlign(VAlign_Bottom)
		.Padding(12.f)
		[
			SNew(SBorder).BorderBackgroundColor(PanelBg()).Padding(8.f)
			[
				BuildActionBar()
			]
		]
	];

	Refresh();
}

TSharedRef<SWidget> STacticalHUDWidget::BuildRoster()
{
	return SNew(SVerticalBox)
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 0, 0, 6)
		[
			SNew(STextBlock).Text(LOCTEXT("RosterTitle", "Disgaea 5 Roster Spawner"))
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 0, 0, 6)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("All", "All"), FOnClicked::CreateLambda([this]() { CategoryFilter = TEXT("all"); RebuildLists(); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("Humanoid", "Humanoid"), FOnClicked::CreateLambda([this]() { CategoryFilter = TEXT("humanoid"); RebuildLists(); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("Monster", "Monster"), FOnClicked::CreateLambda([this]() { CategoryFilter = TEXT("monster"); RebuildLists(); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth()
			[
				MakeButton(LOCTEXT("Unique", "Unique"), FOnClicked::CreateLambda([this]() { CategoryFilter = TEXT("unique"); RebuildLists(); return FReply::Handled(); }))
			]
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 0, 0, 6)
		[
			SNew(SEditableTextBox)
			.HintText(LOCTEXT("SearchHint", "Search classes"))
			.OnTextChanged_Lambda([this](const FText& Text) { SearchText = Text.ToString(); RebuildLists(); })
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 0, 0, 6)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("T1", "T1"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestTier(1); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("T2", "T2"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestTier(2); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("T3", "T3"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestTier(3); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("T4", "T4"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestTier(4); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("T5", "T5"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestTier(5); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth()
			[
				MakeButton(LOCTEXT("T6", "T6"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestTier(6); return FReply::Handled(); }))
			]
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 0, 0, 6)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("Player", "Player"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestTeam(0); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth()
			[
				MakeButton(LOCTEXT("Enemy", "Enemy"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestTeam(1); return FReply::Handled(); }))
			]
		]
		+ SVerticalBox::Slot().FillHeight(1.f)
		[
			SNew(SScrollBox)
			+ SScrollBox::Slot()
			[
				SAssignNew(RosterList, SVerticalBox)
			]
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 6, 0, 0)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("SpawnMode", "Spawn Mode"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestSpawnMode(); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("QuickSpawn", "Quick Spawn"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestSpawnMode(); return FReply::Handled(); }))
			]
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 4, 0, 0)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[
				MakeButton(LOCTEXT("Sample", "Spawn Sample Squad"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestSampleSquad(); return FReply::Handled(); }))
			]
			+ SHorizontalBox::Slot().AutoWidth()
			[
				MakeButton(LOCTEXT("Clear", "Clear Units"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestClearUnits(); return FReply::Handled(); }))
			]
		];
}

TSharedRef<SWidget> STacticalHUDWidget::BuildInspector()
{
	return SNew(SVerticalBox)
		+ SVerticalBox::Slot().AutoHeight()
		[
			SNew(STextBlock).Text(LOCTEXT("InspectorTitle", "Unit Inspector"))
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 6)
		[
			SAssignNew(PortraitImage, SImage)
		]
		+ SVerticalBox::Slot().AutoHeight()
		[
			SAssignNew(InspectorLabel, STextBlock).AutoWrapText(true)
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 8, 0, 4)
		[
			SNew(STextBlock).Text(LOCTEXT("Weapons", "Weapon Picker (378)"))
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 0, 0, 4)
		[
			SNew(SEditableTextBox)
			.HintText(LOCTEXT("WeaponSearch", "Filter weapons"))
			.OnTextChanged_Lambda([this](const FText& Text) { WeaponSearch = Text.ToString(); RebuildLists(); })
		]
		+ SVerticalBox::Slot().FillHeight(0.45f)
		[
			SNew(SScrollBox)
			+ SScrollBox::Slot()
			[
				SAssignNew(WeaponList, SVerticalBox)
			]
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 8, 0, 4)
		[
			SNew(STextBlock).Text(LOCTEXT("Skills", "Skill Picker"))
		]
		+ SVerticalBox::Slot().FillHeight(0.55f)
		[
			SNew(SScrollBox)
			+ SScrollBox::Slot()
			[
				SAssignNew(SkillList, SVerticalBox)
			]
		];
}

TSharedRef<SWidget> STacticalHUDWidget::BuildActionBar()
{
	return SNew(SVerticalBox)
		+ SVerticalBox::Slot().AutoHeight()
		[
			SAssignNew(StatusLabel, STextBlock).Text(LOCTEXT("Ready", "Ready"))
		]
		+ SVerticalBox::Slot().AutoHeight().Padding(0, 6)
		[
			SNew(SHorizontalBox)
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[ MakeButton(LOCTEXT("Move", "Move"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestAction(TEXT("move")); return FReply::Handled(); })) ]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[ MakeButton(LOCTEXT("Attack", "Attack"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestAction(TEXT("attack")); return FReply::Handled(); })) ]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[ MakeButton(LOCTEXT("Skill", "Skill"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestAction(TEXT("skill")); return FReply::Handled(); })) ]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[ MakeButton(LOCTEXT("Lift", "Lift"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestAction(TEXT("lift")); return FReply::Handled(); })) ]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[ MakeButton(LOCTEXT("Throw", "Throw"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestAction(TEXT("throw")); return FReply::Handled(); })) ]
			+ SHorizontalBox::Slot().AutoWidth().Padding(0, 0, 4, 0)
			[ MakeButton(LOCTEXT("CancelMove", "Cancel Move"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestAction(TEXT("cancel_move")); return FReply::Handled(); })) ]
			+ SHorizontalBox::Slot().AutoWidth()
			[ MakeButton(LOCTEXT("EndTurn", "End Turn"), FOnClicked::CreateLambda([this]() { if (GameMode) GameMode->RequestEndTurn(); return FReply::Handled(); })) ]
		]
		+ SVerticalBox::Slot().AutoHeight()
		[
			SNew(SBox).HeightOverride(110.f)
			[
				SNew(SScrollBox)
				+ SScrollBox::Slot()
				[
					SAssignNew(LogList, SVerticalBox)
				]
			]
		];
}

void STacticalHUDWidget::RebuildLists()
{
	if (!GameMode || !GameMode->GetData() || !GameMode->GetData()->IsReady())
	{
		return;
	}
	hd2d::D5Database& DB = GameMode->GetData()->Database();

	if (RosterList.IsValid())
	{
		RosterList->ClearChildren();
		for (const hd2d::FD5ClassData* Cls : DB.filter_classes(HD2DToStd(CategoryFilter), HD2DToStd(SearchText)))
		{
			const FString Id = HD2DToFString(Cls->class_id);
			const FString Label = FString::Printf(TEXT("%s  [%s]"), *HD2DToFString(Cls->name), *HD2DToFString(hd2d::category_name(Cls->category)));
			RosterList->AddSlot().AutoHeight().Padding(0, 1)
			[
				MakeButton(FText::FromString(Label), FOnClicked::CreateLambda([this, Id]()
				{
					if (GameMode) GameMode->RequestSelectClass(Id);
					return FReply::Handled();
				}))
			];
		}
	}

	if (WeaponList.IsValid())
	{
		WeaponList->ClearChildren();
		for (const hd2d::FD5WeaponData* Weapon : DB.filter_weapons(HD2DToStd(WeaponTypeFilter), HD2DToStd(WeaponSearch)))
		{
			const FString Id = HD2DToFString(Weapon->id);
			const FString Label = FString::Printf(TEXT("R%d %s (%s)"), Weapon->rank, *HD2DToFString(Weapon->name), *HD2DToFString(Weapon->type));
			WeaponList->AddSlot().AutoHeight().Padding(0, 1)
			[
				MakeButton(FText::FromString(Label), FOnClicked::CreateLambda([this, Id]()
				{
					if (GameMode) GameMode->RequestEquipWeapon(Id);
					return FReply::Handled();
				}))
			];
		}
	}

	if (SkillList.IsValid())
	{
		SkillList->ClearChildren();
		hd2d::TacticalBattle* Battle = GameMode->GetBattle();
		if (Battle && Battle->selected())
		{
			const hd2d::UnitState* Unit = Battle->selected();
			if (const hd2d::FD5ClassData* Cls = DB.find_class(Unit->class_id))
			{
				for (const hd2d::FD5SkillData* Skill : DB.skills_for_unit(*Cls, Unit->weapon_type))
				{
					const bool bCanPay = Unit->sp >= Skill->sp_cost;
					const FString Id = HD2DToFString(Skill->id);
					const FString Label = FString::Printf(TEXT("%s  SP %d  %s  %s  R%d"),
						*HD2DToFString(Skill->name),
						Skill->sp_cost,
						Skill->has_power ? *FString::Printf(TEXT("%d%%"), Skill->power_percent) : TEXT("util"),
						*HD2DToFString(Skill->aoe_shape),
						Skill->range);
					SkillList->AddSlot().AutoHeight().Padding(0, 1)
					[
						SNew(SButton)
						.IsEnabled(bCanPay)
						.OnClicked_Lambda([this, Id]()
						{
							if (GameMode) GameMode->RequestSkill(Id);
							return FReply::Handled();
						})
						[
							SNew(STextBlock).Text(FText::FromString(Label))
						]
					];
				}
			}
		}
	}
}

void STacticalHUDWidget::Refresh()
{
	if (StatusLabel.IsValid() && GameMode)
	{
		StatusLabel->SetText(FText::FromString(GameMode->StatusText));
	}

	hd2d::TacticalBattle* Battle = GameMode ? GameMode->GetBattle() : nullptr;
	if (InspectorLabel.IsValid())
	{
		FString Text = TEXT("No unit selected.");
		if (Battle && Battle->selected())
		{
			const hd2d::UnitState& U = *Battle->selected();
			Text = FString::Printf(
				TEXT("%s  T%d %s\nHP %d/%d  SP %d/%d\nATK %d  DEF %d  INT %d  RES %d\nHIT %d  SPD %d\nMV %d  JM %d  TH %d  CRT %d  CTR %d\nWeapon: %s\nEvility: %s\n%s\nBuffs: %d  Ailments: %d"),
				*HD2DToFString(U.display_name), U.tier, *HD2DToFString(U.tier_name),
				U.hp, U.max_hp, U.sp, U.max_sp,
				U.stats.atk, U.stats.def, U.stats.intel, U.stats.res,
				U.stats.hit, U.stats.spd,
				U.mv, U.jm, U.th, U.crt, U.counter,
				*HD2DToFString(U.weapon_id),
				*HD2DToFString(U.evility_name),
				*HD2DToFString(U.evility_desc),
				U.buffs.size(), U.ailments.size());

			if (GameMode->GetData())
			{
				if (const hd2d::FD5ClassData* Cls = GameMode->GetData()->Database().find_class(U.class_id))
				{
					Text += TEXT("\nApt HP/ATK/INT: ");
					Text += FString::Printf(TEXT("%d/%d/%d"), Cls->aptitudes.hp, Cls->aptitudes.atk, Cls->aptitudes.intel);
					Text += TEXT("\nElem F/W/I/S: ");
					auto ER = [&](const char* K) { auto It = Cls->elemental_resist.find(K); return It == Cls->elemental_resist.end() ? 0 : It->second; };
					Text += FString::Printf(TEXT("%d/%d/%d/%d"), ER("fire"), ER("wind"), ER("ice"), ER("star"));
				}
			}

			if (PortraitImage.IsValid())
			{
				if (!U.portrait_path.empty() || U.class_id == "sol_badguy")
				{
					if (!PortraitTexture)
					{
						PortraitTexture = FSpriteTextureLoader::LoadPngTexture(FSpriteTextureLoader::ResolvePortraitPath(TEXT("sol_badguy")));
					}
					if (PortraitTexture)
					{
						PortraitBrush = MakeShared<FSlateBrush>();
						PortraitBrush->SetResourceObject(PortraitTexture);
						PortraitBrush->ImageSize = FVector2D(96.f, 148.f);
						PortraitBrush->DrawAs = ESlateBrushDrawType::Image;
						PortraitImage->SetImage(PortraitBrush.Get());
						PortraitImage->SetVisibility(EVisibility::Visible);
					}
				}
				else
				{
					PortraitImage->SetVisibility(EVisibility::Collapsed);
				}
			}
		}
		InspectorLabel->SetText(FText::FromString(Text));
	}

	if (LogList.IsValid() && Battle)
	{
		LogList->ClearChildren();
		const auto& Log = Battle->log();
		const int32 Start = FMath::Max(0, static_cast<int32>(Log.size()) - 12);
		for (int32 i = Start; i < static_cast<int32>(Log.size()); ++i)
		{
			LogList->AddSlot().AutoHeight()
			[
				SNew(STextBlock).Text(FText::FromString(HD2DToFString(Log[static_cast<size_t>(i)].text)))
			];
		}
	}

	RebuildLists();
}

#undef LOCTEXT_NAMESPACE
