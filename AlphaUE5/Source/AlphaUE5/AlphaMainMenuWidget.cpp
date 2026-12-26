#include "AlphaMainMenuWidget.h"
#include "AlphaPlayerCharacter.h"
#include "Blueprint/WidgetTree.h"
#include "Components/Border.h"
#include "Components/Button.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/TextBlock.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/KismetSystemLibrary.h"
#include "Styling/CoreStyle.h"

void UAlphaMainMenuWidget::NativeOnInitialized()
{
	Super::NativeOnInitialized();
	EnsureLayout();
}

void UAlphaMainMenuWidget::BindToPlayer(AAlphaPlayerCharacter* InPlayer)
{
	OwnerPlayer = InPlayer;
	if (OwnerPlayer.IsValid())
	{
		CameraSensitivity = OwnerPlayer->GetTouchLookSensitivity();
	}
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::SetHasStartedGame(bool bStarted)
{
	bGameStarted = bStarted;
	if (PlayButtonLabel)
	{
		PlayButtonLabel->SetText(FText::FromString(bStarted ? TEXT("CONTINUAR") : TEXT("JUGAR")));
	}
}

void UAlphaMainMenuWidget::OpenSettingsPanel(bool bOpen)
{
	bSettingsVisible = bOpen;
	if (SettingsPanel)
	{
		SettingsPanel->SetVisibility(bOpen ? ESlateVisibility::Visible : ESlateVisibility::Collapsed);
	}
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::EnsureLayout()
{
	if (bLayoutBuilt || !WidgetTree)
	{
		return;
	}

	UCanvasPanel* Root = Cast<UCanvasPanel>(WidgetTree->RootWidget);
	if (!Root)
	{
		Root = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("MainMenuRoot"));
		WidgetTree->RootWidget = Root;
	}

	// Fondo oscuro atmosférico semitransparente para dejar entrever el pasillo en niebla detrás
	UBorder* FullScrim = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("MainMenuScrim"));
	FullScrim->SetBrushColor(FLinearColor(0.015f, 0.020f, 0.022f, 0.78f));
	if (UCanvasPanelSlot* S = Root->AddChildToCanvas(FullScrim))
	{
		S->SetAnchors(FAnchors(0.0f, 0.0f, 1.0f, 1.0f));
		S->SetOffsets(FMargin(0.0f));
	}

	// Panel izquierdo elegante para título y botones principales
	UBorder* LeftColumn = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("LeftMenuCard"));
	LeftColumn->SetBrushColor(FLinearColor(0.025f, 0.030f, 0.032f, 0.90f));
	if (UCanvasPanelSlot* S = Root->AddChildToCanvas(LeftColumn))
	{
		S->SetAnchors(FAnchors(0.0f, 0.0f, 0.0f, 1.0f));
		S->SetOffsets(FMargin(0.0f, 0.0f, 360.0f, 0.0f));
	}

	// Título principal: ALPHA (sin texto "Survival Horror")
	UTextBlock* Title = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("MainTitle"));
	Title->SetText(FText::FromString(TEXT("ALPHA")));
	Title->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 48));
	Title->SetColorAndOpacity(FSlateColor(FLinearColor(0.92f, 0.89f, 0.82f, 1.0f)));
	if (UCanvasPanelSlot* S = Root->AddChildToCanvas(Title))
	{
		S->SetAnchors(FAnchors(0.0f, 0.0f, 0.0f, 0.0f));
		S->SetPosition(FVector2D(46.0f, 52.0f));
		S->SetSize(FVector2D(280.0f, 64.0f));
	}

	// Línea carmesí sutil bajo el título
	UBorder* AccentLine = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("TitleAccent"));
	AccentLine->SetBrushColor(FLinearColor(0.72f, 0.18f, 0.14f, 0.95f));
	if (UCanvasPanelSlot* S = Root->AddChildToCanvas(AccentLine))
	{
		S->SetAnchors(FAnchors(0.0f, 0.0f, 0.0f, 0.0f));
		S->SetPosition(FVector2D(48.0f, 118.0f));
		S->SetSize(FVector2D(128.0f, 3.0f));
	}

	UTextBlock* Subtitle = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("MainSubtitle"));
	Subtitle->SetText(FText::FromString(TEXT("SANATORIO SANTA CLARA  ·  03:17")));
	Subtitle->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 11));
	Subtitle->SetColorAndOpacity(FSlateColor(FLinearColor(0.68f, 0.66f, 0.60f, 0.88f)));
	if (UCanvasPanelSlot* S = Root->AddChildToCanvas(Subtitle))
	{
		S->SetAnchors(FAnchors(0.0f, 0.0f, 0.0f, 0.0f));
		S->SetPosition(FVector2D(48.0f, 128.0f));
		S->SetSize(FVector2D(290.0f, 22.0f));
	}

	auto AddMenuBtn = [&](UCanvasPanel* Parent, const FString& Name, const FString& Label,
		const FVector2D& Pos, const FVector2D& Size, const FLinearColor& Bg, TObjectPtr<UTextBlock>* OutLabel = nullptr) -> UButton*
	{
		UButton* Btn = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass(), FName(*Name));
		Btn->SetBackgroundColor(Bg);
		Btn->SetClickMethod(EButtonClickMethod::PreciseClick);
		Btn->SetTouchMethod(EButtonTouchMethod::Down);

		UTextBlock* T = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), FName(*(Name + TEXT("_Lbl"))));
		T->SetText(FText::FromString(Label));
		T->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 15));
		T->SetColorAndOpacity(FSlateColor(FLinearColor(0.95f, 0.93f, 0.88f, 1.0f)));
		Btn->AddChild(T);

		if (OutLabel)
		{
			*OutLabel = T;
		}
		if (UCanvasPanelSlot* S = Parent->AddChildToCanvas(Btn))
		{
			S->SetAnchors(FAnchors(0.0f, 0.0f, 0.0f, 0.0f));
			S->SetPosition(Pos);
			S->SetSize(Size);
		}
		return Btn;
	};

	UButton* BtnPlay = AddMenuBtn(Root, TEXT("BtnMainPlay"), TEXT("JUGAR"),
		FVector2D(48.0f, 196.0f), FVector2D(256.0f, 52.0f),
		FLinearColor(0.18f, 0.28f, 0.22f, 0.95f), &PlayButtonLabel);
	BtnPlay->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandlePlayClicked);

	UButton* BtnSettings = AddMenuBtn(Root, TEXT("BtnMainSettings"), TEXT("AJUSTES"),
		FVector2D(48.0f, 264.0f), FVector2D(256.0f, 52.0f),
		FLinearColor(0.12f, 0.14f, 0.15f, 0.94f));
	BtnSettings->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleSettingsClicked);

	UButton* BtnQuit = AddMenuBtn(Root, TEXT("BtnMainQuit"), TEXT("SALIR"),
		FVector2D(48.0f, 332.0f), FVector2D(256.0f, 48.0f),
		FLinearColor(0.24f, 0.10f, 0.10f, 0.92f));
	BtnQuit->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleQuitClicked);

	UTextBlock* VersionLbl = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("VersionLbl"));
	VersionLbl->SetText(FText::FromString(TEXT("v0.8.1 · Unreal Engine 5.4 Vulkan Mobile")));
	VersionLbl->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 10));
	VersionLbl->SetColorAndOpacity(FSlateColor(FLinearColor(0.55f, 0.56f, 0.54f, 0.78f)));
	if (UCanvasPanelSlot* S = Root->AddChildToCanvas(VersionLbl))
	{
		S->SetAnchors(FAnchors(0.0f, 1.0f, 0.0f, 1.0f));
		S->SetPosition(FVector2D(48.0f, -34.0f));
		S->SetSize(FVector2D(290.0f, 22.0f));
	}

	// =========================================================================
	// PANEL DE AJUSTES (Gráficos + Controles + Audio)
	// =========================================================================
	SettingsPanel = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("MainSettingsPanel"));
	SettingsPanel->SetBrushColor(FLinearColor(0.030f, 0.036f, 0.038f, 0.96f));
	UCanvasPanel* SettingsCanvas = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("SettingsCanvas"));
	SettingsPanel->AddChild(SettingsCanvas);

	if (UCanvasPanelSlot* S = Root->AddChildToCanvas(SettingsPanel))
	{
		S->SetAnchors(FAnchors(0.0f, 0.0f, 1.0f, 1.0f));
		S->SetOffsets(FMargin(390.0f, 36.0f, 36.0f, 36.0f));
	}

	UTextBlock* SettingsHeader = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("SettingsHeader"));
	SettingsHeader->SetText(FText::FromString(TEXT("AJUSTES — GRAFICOS, CONTROLES Y AUDIO")));
	SettingsHeader->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 17));
	SettingsHeader->SetColorAndOpacity(FSlateColor(FLinearColor(0.92f, 0.88f, 0.78f, 1.0f)));
	if (UCanvasPanelSlot* S = SettingsCanvas->AddChildToCanvas(SettingsHeader))
	{
		S->SetPosition(FVector2D(24.0f, 18.0f));
		S->SetSize(FVector2D(520.0f, 28.0f));
	}

	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_Low"), TEXT("BAJO"),
		FVector2D(24.0f, 62.0f), FVector2D(150.0f, 44.0f), FLinearColor(0.14f, 0.16f, 0.16f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandlePresetLow);

	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_Med"), TEXT("MEDIO"),
		FVector2D(186.0f, 62.0f), FVector2D(150.0f, 44.0f), FLinearColor(0.14f, 0.16f, 0.16f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandlePresetMed);

	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_High"), TEXT("ALTO / NIEBLA"),
		FVector2D(348.0f, 62.0f), FVector2D(180.0f, 44.0f), FLinearColor(0.24f, 0.16f, 0.14f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandlePresetHigh);

	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_Shadows"), TEXT("SOMBRAS LINTERNA"),
		FVector2D(24.0f, 120.0f), FVector2D(246.0f, 42.0f), FLinearColor(0.11f, 0.13f, 0.14f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleToggleShadows);

	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_Bloom"), TEXT("BLOOM HDR"),
		FVector2D(282.0f, 120.0f), FVector2D(246.0f, 42.0f), FLinearColor(0.11f, 0.13f, 0.14f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleToggleBloom);

	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_FPS"), TEXT("CONTADOR FPS"),
		FVector2D(24.0f, 174.0f), FVector2D(246.0f, 42.0f), FLinearColor(0.11f, 0.13f, 0.14f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleToggleFps);

	// Sensibilidad de cámara táctil
	SensitivityValueText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("SensLbl"));
	SensitivityValueText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 13));
	SensitivityValueText->SetColorAndOpacity(FSlateColor(FLinearColor(0.86f, 0.84f, 0.78f, 1.0f)));
	if (UCanvasPanelSlot* S = SettingsCanvas->AddChildToCanvas(SensitivityValueText))
	{
		S->SetPosition(FVector2D(24.0f, 236.0f));
		S->SetSize(FVector2D(280.0f, 28.0f));
	}
	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_SensDown"), TEXT(" - "),
		FVector2D(312.0f, 228.0f), FVector2D(64.0f, 38.0f), FLinearColor(0.15f, 0.16f, 0.17f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleSensDown);
	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_SensUp"), TEXT(" + "),
		FVector2D(388.0f, 228.0f), FVector2D(64.0f, 38.0f), FLinearColor(0.15f, 0.16f, 0.17f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleSensUp);

	// Volumen maestro de audio
	VolumeValueText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("VolLbl"));
	VolumeValueText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 13));
	VolumeValueText->SetColorAndOpacity(FSlateColor(FLinearColor(0.86f, 0.84f, 0.78f, 1.0f)));
	if (UCanvasPanelSlot* S = SettingsCanvas->AddChildToCanvas(VolumeValueText))
	{
		S->SetPosition(FVector2D(24.0f, 286.0f));
		S->SetSize(FVector2D(280.0f, 28.0f));
	}
	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_VolDown"), TEXT(" - "),
		FVector2D(312.0f, 278.0f), FVector2D(64.0f, 38.0f), FLinearColor(0.15f, 0.16f, 0.17f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleVolDown);
	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_VolUp"), TEXT(" + "),
		FVector2D(388.0f, 278.0f), FVector2D(64.0f, 38.0f), FLinearColor(0.15f, 0.16f, 0.17f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleVolUp);

	SettingsSummaryText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("SettingsSummary"));
	SettingsSummaryText->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 12));
	SettingsSummaryText->SetColorAndOpacity(FSlateColor(FLinearColor(0.68f, 0.78f, 0.72f, 0.95f)));
	SettingsSummaryText->SetAutoWrapText(true);
	if (UCanvasPanelSlot* S = SettingsCanvas->AddChildToCanvas(SettingsSummaryText))
	{
		S->SetPosition(FVector2D(24.0f, 336.0f));
		S->SetSize(FVector2D(500.0f, 48.0f));
	}

	AddMenuBtn(SettingsCanvas, TEXT("BtnMM_CloseSettings"), TEXT("CERRAR AJUSTES"),
		FVector2D(24.0f, 396.0f), FVector2D(210.0f, 44.0f), FLinearColor(0.16f, 0.24f, 0.18f, 0.95f))
		->OnClicked.AddDynamic(this, &UAlphaMainMenuWidget::HandleCloseSettingsClicked);

	SettingsPanel->SetVisibility(ESlateVisibility::Collapsed);
	bLayoutBuilt = true;
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::ApplyConsoleCommand(const FString& Command)
{
	if (APlayerController* PC = GetOwningPlayer())
	{
		PC->ConsoleCommand(Command, true);
	}
}

void UAlphaMainMenuWidget::ApplyPreset(int32 PresetIndex)
{
	ActivePreset = FMath::Clamp(PresetIndex, 0, 2);
	if (ActivePreset == 0)
	{
		ApplyConsoleCommand(TEXT("sg.ShadowQuality 0"));
		ApplyConsoleCommand(TEXT("sg.PostProcessQuality 0"));
		ApplyConsoleCommand(TEXT("r.ScreenPercentage 75"));
		bShadowsEnabled = false;
	}
	else if (ActivePreset == 1)
	{
		ApplyConsoleCommand(TEXT("sg.ShadowQuality 1"));
		ApplyConsoleCommand(TEXT("sg.PostProcessQuality 1"));
		ApplyConsoleCommand(TEXT("r.ScreenPercentage 90"));
		bShadowsEnabled = true;
	}
	else
	{
		ApplyConsoleCommand(TEXT("sg.ShadowQuality 2"));
		ApplyConsoleCommand(TEXT("sg.PostProcessQuality 2"));
		ApplyConsoleCommand(TEXT("r.ScreenPercentage 100"));
		bShadowsEnabled = true;
	}

	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->SetFlashlightShadowsEnabled(bShadowsEnabled);
	}
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::RefreshSettingsLabels()
{
	if (SensitivityValueText)
	{
		SensitivityValueText->SetText(FText::FromString(
			FString::Printf(TEXT("SENSIBILIDAD CAMARA:  %.2f"), CameraSensitivity)));
	}
	if (VolumeValueText)
	{
		VolumeValueText->SetText(FText::FromString(
			FString::Printf(TEXT("VOLUMEN AUDIO:  %d%%"), FMath::RoundToInt(MasterVolume * 100.0f))));
	}
	if (SettingsSummaryText)
	{
		const TCHAR* PresetStr = (ActivePreset == 0) ? TEXT("BAJO") : (ActivePreset == 1 ? TEXT("MEDIO") : TEXT("ALTO / NIEBLA DENSA"));
		SettingsSummaryText->SetText(FText::FromString(FString::Printf(
			TEXT("Preset: %s  |  Sombras Linterna: %s  |  Bloom: %s  |  FPS: %s"),
			PresetStr,
			bShadowsEnabled ? TEXT("ON") : TEXT("OFF"),
			bBloomEnabled ? TEXT("ON") : TEXT("OFF"),
			bShowFps ? TEXT("ON") : TEXT("OFF"))));
	}
}

void UAlphaMainMenuWidget::HandlePlayClicked()
{
	OpenSettingsPanel(false);
	OnPlayRequested.Broadcast();
}

void UAlphaMainMenuWidget::HandleSettingsClicked()
{
	OpenSettingsPanel(!bSettingsVisible);
}

void UAlphaMainMenuWidget::HandleCloseSettingsClicked()
{
	OpenSettingsPanel(false);
}

void UAlphaMainMenuWidget::HandleQuitClicked()
{
	UKismetSystemLibrary::QuitGame(this, GetOwningPlayer(), EQuitPreference::Quit, false);
}

void UAlphaMainMenuWidget::HandleToggleShadows()
{
	bShadowsEnabled = !bShadowsEnabled;
	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->SetFlashlightShadowsEnabled(bShadowsEnabled);
	}
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::HandleToggleBloom()
{
	bBloomEnabled = !bBloomEnabled;
	ApplyConsoleCommand(bBloomEnabled ? TEXT("r.BloomQuality 3") : TEXT("r.BloomQuality 0"));
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::HandleToggleFps()
{
	bShowFps = !bShowFps;
	OnFpsVisibilityChanged.Broadcast(bShowFps);
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::HandleSensDown()
{
	CameraSensitivity = FMath::Clamp(CameraSensitivity - 0.05f, 0.10f, 0.80f);
	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->SetTouchLookSensitivity(CameraSensitivity);
	}
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::HandleSensUp()
{
	CameraSensitivity = FMath::Clamp(CameraSensitivity + 0.05f, 0.10f, 0.80f);
	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->SetTouchLookSensitivity(CameraSensitivity);
	}
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::HandleVolDown()
{
	MasterVolume = FMath::Clamp(MasterVolume - 0.10f, 0.0f, 1.0f);
	ApplyConsoleCommand(FString::Printf(TEXT("au.GlobalVolume %.2f"), MasterVolume));
	RefreshSettingsLabels();
}

void UAlphaMainMenuWidget::HandleVolUp()
{
	MasterVolume = FMath::Clamp(MasterVolume + 0.10f, 0.0f, 1.0f);
	ApplyConsoleCommand(FString::Printf(TEXT("au.GlobalVolume %.2f"), MasterVolume));
	RefreshSettingsLabels();
}
