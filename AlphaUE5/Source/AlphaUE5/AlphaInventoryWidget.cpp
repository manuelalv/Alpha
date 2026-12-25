#include "AlphaInventoryWidget.h"
#include "AlphaBuildingMapWidget.h"
#include "AlphaPlayerCharacter.h"
#include "AlphaPreviewStage.h"
#include "Blueprint/WidgetTree.h"
#include "Components/Border.h"
#include "Components/Button.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/Image.h"
#include "Components/TextBlock.h"
#include "Components/VerticalBox.h"
#include "Components/WidgetSwitcher.h"
#include "Engine/Texture2D.h"
#include "Engine/TextureRenderTarget2D.h"
#include "Kismet/KismetSystemLibrary.h"
#include "Materials/MaterialInterface.h"
#include "Rendering/DrawElements.h"
#include "Styling/CoreStyle.h"

namespace
{
	constexpr float CellSizePx = 74.0f;
	constexpr float GridOriginX = 28.0f;
	constexpr float GridOriginY = 44.0f;
}

void UAlphaInventoryWidget::NativeOnInitialized()
{
	Super::NativeOnInitialized();
	EnsureDefaultLayout();
}

void UAlphaInventoryWidget::EnsureDefaultLayout()
{
	if (bLayoutBuilt || !WidgetTree)
	{
		return;
	}

	UCanvasPanel* Root = Cast<UCanvasPanel>(WidgetTree->RootWidget);
	if (!Root)
	{
		Root = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("InventoryRoot"));
		WidgetTree->RootWidget = Root;
	}

	// Fondo oscuro opaco estilo RE4 Remake (sin patrones moiré ni sangrado brillante del mundo)
	UBorder* SolidDarkBackdrop = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("SolidDarkBackdrop"));
	SolidDarkBackdrop->SetBrushColor(FLinearColor(0.018f, 0.022f, 0.024f, 0.985f));
	if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(SolidDarkBackdrop))
	{
		Slot->SetAnchors(FAnchors(0.0f, 0.0f, 1.0f, 1.0f));
		Slot->SetOffsets(FMargin(0.0f));
	}

	if (!BackdropFilmGrain)
	{
		BackdropFilmGrain = WidgetTree->ConstructWidget<UImage>(UImage::StaticClass(), TEXT("BackdropFilmGrain"));
		if (UMaterialInterface* GrainMat = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/UI/M_UI_FilmGrainVignette")))
		{
			BackdropFilmGrain->SetBrushFromMaterial(GrainMat);
		}
		else
		{
			BackdropFilmGrain->SetColorAndOpacity(FLinearColor(0.02f, 0.024f, 0.024f, 0.98f));
		}
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(BackdropFilmGrain))
		{
			Slot->SetAnchors(FAnchors(0.0f, 0.0f, 1.0f, 1.0f));
			Slot->SetOffsets(FMargin(0.0f));
		}
	}

	auto AddStyledBtn = [&](UCanvasPanel* Parent, const FString& Name, const FString& Text,
		const FAnchors& Anchors, const FVector2D& Pos, const FVector2D& Size, const FLinearColor& Bg) -> UButton*
	{
		UButton* B = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass(), FName(*Name));
		B->SetBackgroundColor(Bg);
		UTextBlock* T = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), FName(*(Name + TEXT("_T"))));
		T->SetText(FText::FromString(Text));
		T->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 13));
		T->SetColorAndOpacity(FSlateColor(FLinearColor(0.95f, 0.92f, 0.84f, 1.0f)));
		B->AddChild(T);
		if (UCanvasPanelSlot* S = Parent->AddChildToCanvas(B))
		{
			S->SetAnchors(Anchors);
			S->SetPosition(Pos);
			S->SetSize(Size);
		}
		return B;
	};

	// Barra superior: ALPHA + 4 pestañas + VOLVER
	UTextBlock* Brand = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("BrandTitle"));
	Brand->SetText(FText::FromString(TEXT("ALPHA")));
	Brand->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 20));
	Brand->SetColorAndOpacity(FSlateColor(FLinearColor(0.88f, 0.32f, 0.24f, 1.0f)));
	if (UCanvasPanelSlot* S = Root->AddChildToCanvas(Brand))
	{
		S->SetAnchors(FAnchors(0.0f, 0.0f, 0.0f, 0.0f));
		S->SetPosition(FVector2D(24.0f, 14.0f));
		S->SetSize(FVector2D(120.0f, 34.0f));
	}

	const TArray<FString> TabTitles = { TEXT("MALETIN"), TEXT("MAPA"), TEXT("DOCUMENTOS"), TEXT("GRAFICOS") };
	TabButtons.Reset();
	for (int32 i = 0; i < TabTitles.Num(); ++i)
	{
		UButton* TB = AddStyledBtn(
			Root, FString::Printf(TEXT("BtnTab_%d"), i), TabTitles[i],
			FAnchors(0.0f, 0.0f, 0.0f, 0.0f),
			FVector2D(170.0f + i * 138.0f, 12.0f), FVector2D(128.0f, 36.0f),
			FLinearColor(0.12f, 0.13f, 0.13f, 0.88f));
		TabButtons.Add(TB);
	}
	if (TabButtons.Num() == 4)
	{
		TabButtons[0]->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleTabAttache);
		TabButtons[1]->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleTabMap);
		TabButtons[2]->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleTabDocs);
		TabButtons[3]->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleTabGraphics);
	}

	UButton* BtnResume = AddStyledBtn(
		Root, TEXT("BtnResumeGame"), TEXT("VOLVER AL JUEGO"),
		FAnchors(1.0f, 0.0f, 1.0f, 0.0f),
		FVector2D(-186.0f, 12.0f), FVector2D(164.0f, 36.0f),
		FLinearColor(0.14f, 0.24f, 0.16f, 0.92f));
	BtnResume->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleResumeClicked);

	// Contenedor principal de pestañas
	if (!TabSwitcher)
	{
		TabSwitcher = WidgetTree->ConstructWidget<UWidgetSwitcher>(UWidgetSwitcher::StaticClass(), TEXT("TabSwitcher"));
		if (UCanvasPanelSlot* S = Root->AddChildToCanvas(TabSwitcher))
		{
			S->SetAnchors(FAnchors(0.0f, 0.0f, 1.0f, 1.0f));
			S->SetOffsets(FMargin(20.0f, 60.0f, 20.0f, 16.0f));
		}
	}

	// =========================================================================
	// TAB 0: MALETIN (Mateo 3D + ECG izquierda | Maletín 7x4 + menú contextual derecha)
	// =========================================================================
	UCanvasPanel* PageAttache = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("Page_Attache"));
	TabSwitcher->AddChild(PageAttache);

	if (!MateoPreviewImage)
	{
		MateoPreviewImage = WidgetTree->ConstructWidget<UImage>(UImage::StaticClass(), TEXT("MateoPreviewImage"));
		if (UCanvasPanelSlot* S = PageAttache->AddChildToCanvas(MateoPreviewImage))
		{
			S->SetAnchors(FAnchors(0.0f, 0.0f, 0.30f, 0.80f));
			S->SetOffsets(FMargin(0.0f));
		}
	}

	if (!HealthStatusText)
	{
		HealthStatusText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("HealthStatusText"));
		HealthStatusText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 12));
		HealthStatusText->SetColorAndOpacity(FSlateColor(FLinearColor(0.42f, 0.88f, 0.50f, 1.0f)));
		HealthStatusText->SetJustification(ETextJustify::Center);
		if (UCanvasPanelSlot* S = PageAttache->AddChildToCanvas(HealthStatusText))
		{
			S->SetAnchors(FAnchors(0.0f, 0.88f, 0.30f, 0.94f));
			S->SetOffsets(FMargin(0.0f));
		}
	}

	if (!ObjectiveText)
	{
		ObjectiveText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("ObjectiveText"));
		ObjectiveText->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 11));
		ObjectiveText->SetColorAndOpacity(FSlateColor(FLinearColor(0.76f, 0.73f, 0.66f, 0.88f)));
		ObjectiveText->SetJustification(ETextJustify::Center);
		ObjectiveText->SetAutoWrapText(true);
		if (UCanvasPanelSlot* S = PageAttache->AddChildToCanvas(ObjectiveText))
		{
			S->SetAnchors(FAnchors(0.0f, 0.94f, 0.30f, 1.0f));
			S->SetOffsets(FMargin(0.0f));
		}
	}

	if (!AttacheGridCanvas)
	{
		AttacheGridCanvas = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("AttacheGridCanvas"));
		if (UCanvasPanelSlot* S = PageAttache->AddChildToCanvas(AttacheGridCanvas))
		{
			S->SetAnchors(FAnchors(0.32f, 0.01f, 0.99f, 0.77f));
			S->SetOffsets(FMargin(0.0f));
		}
	}

	if (!SelectedItemTitle)
	{
		SelectedItemTitle = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("SelectedItemTitle"));
		SelectedItemTitle->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 19));
		SelectedItemTitle->SetColorAndOpacity(FSlateColor(FLinearColor(0.96f, 0.93f, 0.84f, 1.0f)));
		SelectedItemTitle->SetJustification(ETextJustify::Center);
		if (UCanvasPanelSlot* S = PageAttache->AddChildToCanvas(SelectedItemTitle))
		{
			S->SetAnchors(FAnchors(0.33f, 0.79f, 0.97f, 0.86f));
			S->SetOffsets(FMargin(0.0f));
		}
	}

	if (!SelectedItemDesc)
	{
		SelectedItemDesc = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("SelectedItemDesc"));
		SelectedItemDesc->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 13));
		SelectedItemDesc->SetColorAndOpacity(FSlateColor(FLinearColor(0.84f, 0.81f, 0.74f, 0.94f)));
		SelectedItemDesc->SetJustification(ETextJustify::Center);
		SelectedItemDesc->SetAutoWrapText(true);
		if (UCanvasPanelSlot* S = PageAttache->AddChildToCanvas(SelectedItemDesc))
		{
			S->SetAnchors(FAnchors(0.33f, 0.86f, 0.97f, 1.0f));
			S->SetOffsets(FMargin(0.0f));
		}
	}

	// Menú contextual flotante (Inspeccionar, Equipar, Mover, Rotar 90°, Descartar)
	if (!ContextMenuPanel)
	{
		ContextMenuPanel = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("ContextMenuPanel"));
		ContextMenuPanel->SetBrushColor(FLinearColor(0.03f, 0.034f, 0.034f, 0.95f));
		UVerticalBox* CtxVBox = WidgetTree->ConstructWidget<UVerticalBox>(UVerticalBox::StaticClass(), TEXT("CtxVBox"));
		ContextMenuPanel->AddChild(CtxVBox);

		auto AddCtxBtn = [&](const FString& Name, const FString& Label) -> UButton*
		{
			UButton* B = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass(), FName(*Name));
			B->SetBackgroundColor(FLinearColor(0.11f, 0.12f, 0.12f, 0.90f));
			UTextBlock* T = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), FName(*(Name + TEXT("_T"))));
			T->SetText(FText::FromString(Label));
			T->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 13));
			T->SetColorAndOpacity(FSlateColor(FLinearColor(0.95f, 0.92f, 0.86f, 1.0f)));
			B->AddChild(T);
			CtxVBox->AddChild(B);
			return B;
		};

		AddCtxBtn(TEXT("CtxInspect"), TEXT("  Inspeccionar 3D"))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleCtxInspect);
		AddCtxBtn(TEXT("CtxEquip"),   TEXT("  Equipar / Usar"))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleCtxEquip);
		AddCtxBtn(TEXT("CtxMove"),    TEXT("  Mover en maletin"))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleCtxMove);
		AddCtxBtn(TEXT("CtxRotate"),  TEXT("  Rotar 90°"))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleCtxRotate);
		AddCtxBtn(TEXT("CtxDiscard"), TEXT("  Descartar"))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleCtxDiscard);

		if (UCanvasPanelSlot* S = PageAttache->AddChildToCanvas(ContextMenuPanel))
		{
			S->SetAnchors(FAnchors(1.0f, 0.0f, 1.0f, 0.0f));
			S->SetPosition(FVector2D(-215.0f, 44.0f));
			S->SetSize(FVector2D(196.0f, 195.0f));
			S->SetZOrder(25);
		}
		ContextMenuPanel->SetVisibility(ESlateVisibility::Collapsed);
	}

	// =========================================================================
	// TAB 1: MAPA (Plano arquitectónico 1:1 de las 5 salas)
	// =========================================================================
	if (!BuildingMapWidget)
	{
		BuildingMapWidget = WidgetTree->ConstructWidget<UAlphaBuildingMapWidget>(UAlphaBuildingMapWidget::StaticClass(), TEXT("BuildingMapWidget"));
	}
	TabSwitcher->AddChild(BuildingMapWidget);

	// =========================================================================
	// TAB 2: DOCUMENTOS (Expediente #407 + notas recogidas)
	// =========================================================================
	UCanvasPanel* PageDocs = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("Page_Documents"));
	TabSwitcher->AddChild(PageDocs);

	DocumentsListBox = WidgetTree->ConstructWidget<UVerticalBox>(UVerticalBox::StaticClass(), TEXT("DocumentsListBox"));
	if (UCanvasPanelSlot* S = PageDocs->AddChildToCanvas(DocumentsListBox))
	{
		S->SetAnchors(FAnchors(0.0f, 0.0f, 0.34f, 1.0f));
		S->SetOffsets(FMargin(8.0f));
	}

	DocumentReaderTitle = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("DocumentReaderTitle"));
	DocumentReaderTitle->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 18));
	DocumentReaderTitle->SetColorAndOpacity(FSlateColor(FLinearColor(0.88f, 0.34f, 0.26f, 1.0f)));
	DocumentReaderTitle->SetText(FText::FromString(TEXT("ARCHIVO DE DOCUMENTOS — EXPEDIENTE #407")));
	if (UCanvasPanelSlot* S = PageDocs->AddChildToCanvas(DocumentReaderTitle))
	{
		S->SetAnchors(FAnchors(0.37f, 0.02f, 0.98f, 0.12f));
		S->SetOffsets(FMargin(0.0f));
	}

	DocumentReaderBody = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("DocumentReaderBody"));
	DocumentReaderBody->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 15));
	DocumentReaderBody->SetColorAndOpacity(FSlateColor(FLinearColor(0.88f, 0.85f, 0.78f, 1.0f)));
	DocumentReaderBody->SetAutoWrapText(true);
	if (UCanvasPanelSlot* S = PageDocs->AddChildToCanvas(DocumentReaderBody))
	{
		S->SetAnchors(FAnchors(0.37f, 0.14f, 0.98f, 0.96f));
		S->SetOffsets(FMargin(0.0f));
	}

	// =========================================================================
	// TAB 3: GRAFICOS (Presets móviles + toggles sombras, bloom, grano, FPS)
	// =========================================================================
	UCanvasPanel* PageGfx = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("Page_Graphics"));
	TabSwitcher->AddChild(PageGfx);

	AddStyledBtn(PageGfx, TEXT("BtnGfxLow"),  TEXT("PRESET: BAJO"),              FAnchors(0, 0, 0, 0), FVector2D(40.0f, 36.0f),  FVector2D(220.0f, 44.0f), FLinearColor(0.14f, 0.15f, 0.15f, 0.92f))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandlePresetLow);
	AddStyledBtn(PageGfx, TEXT("BtnGfxMed"),  TEXT("PRESET: MEDIO"),             FAnchors(0, 0, 0, 0), FVector2D(280.0f, 36.0f), FVector2D(220.0f, 44.0f), FLinearColor(0.14f, 0.15f, 0.15f, 0.92f))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandlePresetMed);
	AddStyledBtn(PageGfx, TEXT("BtnGfxHigh"), TEXT("PRESET: ALTO / NIEBLA DENSA"), FAnchors(0, 0, 0, 0), FVector2D(520.0f, 36.0f), FVector2D(270.0f, 44.0f), FLinearColor(0.24f, 0.14f, 0.12f, 0.94f))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandlePresetHigh);

	AddStyledBtn(PageGfx, TEXT("BtnTogShadows"), TEXT("SOMBRAS LINTERNA: ON/OFF"), FAnchors(0, 0, 0, 0), FVector2D(40.0f, 112.0f),  FVector2D(290.0f, 44.0f), FLinearColor(0.11f, 0.13f, 0.13f, 0.90f))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleToggleFlashlightShadows);
	AddStyledBtn(PageGfx, TEXT("BtnTogBloom"),   TEXT("BLOOM HDR: ON/OFF"),        FAnchors(0, 0, 0, 0), FVector2D(350.0f, 112.0f), FVector2D(250.0f, 44.0f), FLinearColor(0.11f, 0.13f, 0.13f, 0.90f))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleToggleBloom);
	AddStyledBtn(PageGfx, TEXT("BtnTogGrain"),   TEXT("GRANO FILMICO: ON/OFF"),    FAnchors(0, 0, 0, 0), FVector2D(40.0f, 174.0f),  FVector2D(290.0f, 44.0f), FLinearColor(0.11f, 0.13f, 0.13f, 0.90f))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleToggleFilmGrain);
	AddStyledBtn(PageGfx, TEXT("BtnTogFps"),     TEXT("CONTADOR FPS: ON/OFF"),     FAnchors(0, 0, 0, 0), FVector2D(350.0f, 174.0f), FVector2D(250.0f, 44.0f), FLinearColor(0.11f, 0.13f, 0.13f, 0.90f))->OnClicked.AddDynamic(this, &UAlphaInventoryWidget::HandleToggleFps);

	GraphicsStatusText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("GraphicsStatusText"));
	GraphicsStatusText->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 14));
	GraphicsStatusText->SetColorAndOpacity(FSlateColor(FLinearColor(0.82f, 0.80f, 0.72f, 0.95f)));
	if (UCanvasPanelSlot* S = PageGfx->AddChildToCanvas(GraphicsStatusText))
	{
		S->SetAnchors(FAnchors(0, 0, 0, 0));
		S->SetPosition(FVector2D(40.0f, 248.0f));
		S->SetSize(FVector2D(760.0f, 80.0f));
	}

	bLayoutBuilt = true;
	SelectTab(0);
}

void UAlphaInventoryWidget::InitializeInventoryUI(AAlphaPlayerCharacter* InPlayer, AAlphaPreviewStage* InMateoStage)
{
	EnsureDefaultLayout();
	OwnerPlayer = InPlayer;
	MateoStage = InMateoStage;

	if (MateoStage.IsValid() && MateoPreviewImage)
	{
		if (UTextureRenderTarget2D* RT = MateoStage->EnsureRenderTarget(512, 768))
		{
			FSlateBrush Brush;
			Brush.SetResourceObject(RT);
			Brush.ImageSize = FVector2D(512.0f, 768.0f);
			MateoPreviewImage->SetBrush(Brush);
		}
	}

	RefreshAllTabs();
}

void UAlphaInventoryWidget::RefreshAllTabs()
{
	bMoveModeActive = false;
	if (OwnerPlayer.IsValid())
	{
		if (UAlphaInventoryComponent* Inv = OwnerPlayer->GetInventoryComponent())
		{
			bOtherworldAlert = Inv->IsOtherworldActive();
			CurrentBPM = Inv->GetHeartRateBPM();

			if (HealthStatusText)
			{
				const FString StateStr = bOtherworldAlert
					? FString::Printf(TEXT("ESTADO: ALERTA  |  PULSO: %d BPM"), FMath::RoundToInt(CurrentBPM))
					: FString::Printf(TEXT("ESTADO: ESTABLE  |  PULSO: %d BPM"), FMath::RoundToInt(CurrentBPM));
				HealthStatusText->SetText(FText::FromString(StateStr));
				HealthStatusText->SetColorAndOpacity(FSlateColor(
					bOtherworldAlert ? FLinearColor(0.95f, 0.54f, 0.22f, 1.0f) : FLinearColor(0.42f, 0.88f, 0.50f, 1.0f)));
			}
			if (ObjectiveText)
			{
				ObjectiveText->SetText(Inv->GetCurrentObjective());
			}
		}
		if (BuildingMapWidget)
		{
			BuildingMapWidget->RefreshFromPlayer(OwnerPlayer.Get());
		}
	}

	RebuildAttacheGrid();
	RebuildDocumentsList();
	UpdateSelectedItemInspector();

	if (GraphicsStatusText)
	{
		const TCHAR* PresetNames[] = { TEXT("BAJO"), TEXT("MEDIO"), TEXT("ALTO / NIEBLA DENSA") };
		GraphicsStatusText->SetText(FText::FromString(FString::Printf(
			TEXT("Preset: %s  |  Sombras Linterna: %s  |  Bloom: %s  |  Grano: %s  |  FPS: %s"),
			PresetNames[FMath::Clamp(ActivePreset, 0, 2)],
			bFlashlightShadowsEnabled ? TEXT("ON") : TEXT("OFF"),
			bBloomEnabled ? TEXT("ON") : TEXT("OFF"),
			bFilmGrainEnabled ? TEXT("ON") : TEXT("OFF"),
			bShowFpsEnabled ? TEXT("ON") : TEXT("OFF"))));
	}
}

void UAlphaInventoryWidget::SelectTab(int32 TabIndex)
{
	if (!TabSwitcher)
	{
		return;
	}
	const int32 Clamped = FMath::Clamp(TabIndex, 0, 3);
	TabSwitcher->SetActiveWidgetIndex(Clamped);
	bContextMenuOpen = false;
	if (ContextMenuPanel)
	{
		ContextMenuPanel->SetVisibility(ESlateVisibility::Collapsed);
	}

	for (int32 i = 0; i < TabButtons.Num(); ++i)
	{
		if (TabButtons[i])
		{
			TabButtons[i]->SetBackgroundColor(i == Clamped
				? FLinearColor(0.28f, 0.14f, 0.12f, 0.96f)
				: FLinearColor(0.09f, 0.10f, 0.10f, 0.86f));
		}
	}

	if (Clamped == 1 && BuildingMapWidget && OwnerPlayer.IsValid())
	{
		BuildingMapWidget->RefreshFromPlayer(OwnerPlayer.Get());
	}
}

void UAlphaInventoryWidget::RebuildAttacheGrid()
{
	if (!AttacheGridCanvas || !WidgetTree || !OwnerPlayer.IsValid())
	{
		return;
	}
	UAlphaInventoryComponent* Inv = OwnerPlayer->GetInventoryComponent();
	if (!Inv)
	{
		return;
	}

	AttacheGridCanvas->ClearChildren();

	// Carcasa metálica de aluminio cepillado del maletín 7 x 4
	UBorder* CaseFrame = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("AttacheFrame"));
	CaseFrame->SetBrushColor(FLinearColor(0.075f, 0.082f, 0.084f, 0.96f));
	if (UCanvasPanelSlot* S = AttacheGridCanvas->AddChildToCanvas(CaseFrame))
	{
		S->SetPosition(FVector2D(GridOriginX - 14.0f, GridOriginY - 30.0f));
		S->SetSize(FVector2D(UAlphaInventoryComponent::GridCols * CellSizePx + 28.0f, UAlphaInventoryComponent::GridRows * CellSizePx + 44.0f));
	}

	UTextBlock* CaseHdr = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("AttacheHeader"));
	CaseHdr->SetText(FText::FromString(bMoveModeActive ? TEXT("MALETIN 7x4 — TOCA UNA CELDA LIBRE PARA MOVER") : TEXT("MALETIN TACTICO (7 x 4)")));
	CaseHdr->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 12));
	CaseHdr->SetColorAndOpacity(FSlateColor(FLinearColor(0.86f, 0.84f, 0.76f, 0.92f)));
	if (UCanvasPanelSlot* S = AttacheGridCanvas->AddChildToCanvas(CaseHdr))
	{
		S->SetPosition(FVector2D(GridOriginX, GridOriginY - 22.0f));
		S->SetSize(FVector2D(480.0f, 20.0f));
	}

	// 28 celdas empotradas (también permiten elegir destino en modo Mover)
	for (int32 Y = 0; Y < UAlphaInventoryComponent::GridRows; ++Y)
	{
		for (int32 X = 0; X < UAlphaInventoryComponent::GridCols; ++X)
		{
			UBorder* Cell = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass());
			Cell->SetBrushColor(FLinearColor(0.030f, 0.035f, 0.036f, 0.96f));
			if (UCanvasPanelSlot* S = AttacheGridCanvas->AddChildToCanvas(Cell))
			{
				S->SetPosition(FVector2D(GridOriginX + X * CellSizePx + 2.0f, GridOriginY + Y * CellSizePx + 2.0f));
				S->SetSize(FVector2D(CellSizePx - 4.0f, CellSizePx - 4.0f));
			}
		}
	}

	// Fichas de objetos con sus iconos 3D (T_UI_r_*.png)
	for (const FAlphaInventoryItem& Item : Inv->GetItems())
	{
		const bool bSelected = (Item.ItemID == SelectedItemID);
		FLinearColor BgCol(0.12f, 0.16f, 0.19f, 0.94f);
		if (Item.Category == EAlphaItemCategory::KeyItem)
		{
			BgCol = FLinearColor(0.28f, 0.21f, 0.09f, 0.94f);
		}
		else if (Item.Category == EAlphaItemCategory::Document)
		{
			BgCol = FLinearColor(0.20f, 0.13f, 0.12f, 0.94f);
		}
		if (bSelected)
		{
			BgCol = BgCol * 1.45f;
			BgCol.A = 1.0f;
		}

		UBorder* ItemCard = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass());
		ItemCard->SetBrushColor(BgCol);

		UImage* IconImg = WidgetTree->ConstructWidget<UImage>(UImage::StaticClass());
		if (!Item.IconAssetPath.IsEmpty())
		{
			if (UTexture2D* IconTex = LoadObject<UTexture2D>(nullptr, *Item.IconAssetPath))
			{
				IconImg->SetBrushFromTexture(IconTex, false);
			}
		}
		if (Item.bRotated90)
		{
			IconImg->SetRenderTransformAngle(90.0f);
		}
		ItemCard->AddChild(IconImg);

		if (UCanvasPanelSlot* S = AttacheGridCanvas->AddChildToCanvas(ItemCard))
		{
			S->SetPosition(FVector2D(GridOriginX + Item.GridX * CellSizePx + 4.0f, GridOriginY + Item.GridY * CellSizePx + 4.0f));
			S->SetSize(FVector2D(Item.GetEffectiveWidth() * CellSizePx - 8.0f, Item.GetEffectiveHeight() * CellSizePx - 8.0f));
		}
	}
}

void UAlphaInventoryWidget::RebuildDocumentsList()
{
	if (!DocumentsListBox || !WidgetTree || !OwnerPlayer.IsValid())
	{
		return;
	}
	UAlphaInventoryComponent* Inv = OwnerPlayer->GetInventoryComponent();
	if (!Inv)
	{
		return;
	}

	DocumentsListBox->ClearChildren();
	const TArray<FAlphaDocumentEntry>& Docs = Inv->GetDocuments();
	for (int32 i = 0; i < Docs.Num(); ++i)
	{
		UTextBlock* Entry = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass());
		Entry->SetText(FText::Format(FText::FromString(TEXT("• {0}")), Docs[i].Title));
		Entry->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 13));
		Entry->SetColorAndOpacity(FSlateColor(FLinearColor(0.90f, 0.87f, 0.80f, 0.96f)));
		DocumentsListBox->AddChild(Entry);
	}

	if (Docs.Num() > 0 && DocumentReaderTitle && DocumentReaderBody)
	{
		const FAlphaDocumentEntry& Latest = Docs.Last();
		DocumentReaderTitle->SetText(Latest.Title);
		DocumentReaderBody->SetText(Latest.BodyText);
	}
}

void UAlphaInventoryWidget::UpdateSelectedItemInspector()
{
	if (!OwnerPlayer.IsValid())
	{
		return;
	}
	UAlphaInventoryComponent* Inv = OwnerPlayer->GetInventoryComponent();
	if (!Inv)
	{
		return;
	}

	FAlphaInventoryItem Item;
	if (!Inv->FindItem(SelectedItemID, Item) && Inv->GetItems().Num() > 0)
	{
		Item = Inv->GetItems()[0];
		SelectedItemID = Item.ItemID;
	}

	if (SelectedItemTitle)
	{
		SelectedItemTitle->SetText(Item.DisplayName);
	}
	if (SelectedItemDesc)
	{
		SelectedItemDesc->SetText(Item.Description);
	}
	if (ContextMenuPanel)
	{
		ContextMenuPanel->SetVisibility(bContextMenuOpen ? ESlateVisibility::Visible : ESlateVisibility::Collapsed);
	}
}

void UAlphaInventoryWidget::SelectGridItem(FName ItemID)
{
	SelectedItemID = ItemID;
	bMoveModeActive = false;
	bContextMenuOpen = true;
	RebuildAttacheGrid();
	UpdateSelectedItemInspector();
}

void UAlphaInventoryWidget::SelectGridCellForMove(int32 CellX, int32 CellY)
{
	if (!OwnerPlayer.IsValid())
	{
		return;
	}
	if (UAlphaInventoryComponent* Inv = OwnerPlayer->GetInventoryComponent())
	{
		FAlphaInventoryItem Item;
		if (Inv->FindItem(SelectedItemID, Item))
		{
			Inv->TryMoveItem(SelectedItemID, CellX, CellY, Item.bRotated90);
		}
	}
	bMoveModeActive = false;
	bContextMenuOpen = false;
	RebuildAttacheGrid();
	UpdateSelectedItemInspector();
}

void UAlphaInventoryWidget::NativeTick(const FGeometry& MyGeometry, float InDeltaTime)
{
	Super::NativeTick(MyGeometry, InDeltaTime);
	EcgTime += InDeltaTime * (bOtherworldAlert ? 1.8f : 1.0f);
}

int32 UAlphaInventoryWidget::NativePaint(
	const FPaintArgs& Args,
	const FGeometry& AllottedGeometry,
	const FSlateRect& MyCullingRect,
	FSlateWindowElementList& OutDrawElements,
	int32 LayerId,
	const FWidgetStyle& InWidgetStyle,
	bool bParentEnabled) const
{
	int32 Layer = Super::NativePaint(Args, AllottedGeometry, MyCullingRect, OutDrawElements, LayerId, InWidgetStyle, bParentEnabled);

	// Monitor ECG animado en vivo en la pestaña MALETIN (abajo izquierda)
	if (TabSwitcher && TabSwitcher->GetActiveWidgetIndex() == 0)
	{
		const FVector2D Size = AllottedGeometry.GetLocalSize();
		const FVector2D EcgOrigin(26.0f, Size.Y * 0.80f);
		const FVector2D EcgSize(Size.X * 0.27f, 36.0f);
		const FSlateBrush* WhiteBrush = FCoreStyle::Get().GetBrush(TEXT("WhiteBrush"));

		FSlateDrawElement::MakeBox(
			OutDrawElements, ++Layer,
			AllottedGeometry.ToPaintGeometry(EcgSize, FSlateLayoutTransform(EcgOrigin)),
			WhiteBrush, ESlateDrawEffect::None, FLinearColor(0.015f, 0.032f, 0.025f, 0.92f));

		TArray<FVector2D> Pts;
		constexpr int32 Steps = 64;
		Pts.Reserve(Steps);
		for (int32 i = 0; i < Steps; ++i)
		{
			const float Nx = static_cast<float>(i) / static_cast<float>(Steps - 1);
			const float Ph = FMath::Fmod(FMath::Fmod(Nx * 2.2f - EcgTime, 1.0f) + 1.0f, 1.0f);
			float YOff = 0.0f;
			if (Ph > 0.42f && Ph < 0.46f)      { YOff = -4.0f; }
			else if (Ph >= 0.46f && Ph < 0.50f){ YOff = 10.0f; }
			else if (Ph >= 0.50f && Ph < 0.54f){ YOff = -13.0f; }
			else if (Ph >= 0.54f && Ph < 0.59f){ YOff = 5.0f; }
			Pts.Add(FVector2D(EcgOrigin.X + Nx * EcgSize.X, EcgOrigin.Y + EcgSize.Y * 0.52f + YOff));
		}

		const FLinearColor WaveCol = bOtherworldAlert
			? FLinearColor(0.96f, 0.46f, 0.18f, 0.96f)
			: FLinearColor(0.32f, 0.90f, 0.46f, 0.94f);
		FSlateDrawElement::MakeLines(OutDrawElements, ++Layer, AllottedGeometry.ToPaintGeometry(), Pts, ESlateDrawEffect::None, WaveCol, true, 2.0f);
	}

	return Layer;
}

FReply UAlphaInventoryWidget::NativeOnMouseButtonDown(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent)
{
	if (!TabSwitcher || TabSwitcher->GetActiveWidgetIndex() != 0)
	{
		return FReply::Unhandled();
	}

	const FVector2D LocalPos = InGeometry.AbsoluteToLocal(InMouseEvent.GetScreenSpacePosition());
	const FVector2D Size = InGeometry.GetLocalSize();

	// Columna izquierda -> arrastrar para girar a Mateo Reyes 360°
	if (LocalPos.X < Size.X * 0.31f && LocalPos.Y > 60.0f)
	{
		bDraggingMateo = true;
		LastDragPos = InMouseEvent.GetScreenSpacePosition();
		return FReply::Handled();
	}

	// Columna derecha -> clic en celda del maletín 7x4
	if (AttacheGridCanvas && OwnerPlayer.IsValid())
	{
		const FGeometry GridGeo = AttacheGridCanvas->GetCachedGeometry();
		const FVector2D GridLocal = GridGeo.AbsoluteToLocal(InMouseEvent.GetScreenSpacePosition());
		const int32 CellX = FMath::FloorToInt((GridLocal.X - GridOriginX) / CellSizePx);
		const int32 CellY = FMath::FloorToInt((GridLocal.Y - GridOriginY) / CellSizePx);

		if (CellX >= 0 && CellX < UAlphaInventoryComponent::GridCols && CellY >= 0 && CellY < UAlphaInventoryComponent::GridRows)
		{
			if (bMoveModeActive)
			{
				SelectGridCellForMove(CellX, CellY);
				return FReply::Handled();
			}

			if (UAlphaInventoryComponent* Inv = OwnerPlayer->GetInventoryComponent())
			{
				for (const FAlphaInventoryItem& Item : Inv->GetItems())
				{
					if (CellX >= Item.GridX && CellX < Item.GridX + Item.GetEffectiveWidth() &&
						CellY >= Item.GridY && CellY < Item.GridY + Item.GetEffectiveHeight())
					{
						SelectGridItem(Item.ItemID);
						return FReply::Handled();
					}
				}
			}
		}
	}

	return FReply::Unhandled();
}

FReply UAlphaInventoryWidget::NativeOnMouseButtonUp(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent)
{
	bDraggingMateo = false;
	return FReply::Handled();
}

FReply UAlphaInventoryWidget::NativeOnMouseMove(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent)
{
	if (!bDraggingMateo || !MateoStage.IsValid())
	{
		return FReply::Unhandled();
	}
	const FVector2D Cur = InMouseEvent.GetScreenSpacePosition();
	const FVector2D Delta = Cur - LastDragPos;
	LastDragPos = Cur;
	MateoStage->AddRotationDelta(Delta.X * 0.65f, 0.0f, false);
	return FReply::Handled();
}

FReply UAlphaInventoryWidget::NativeOnTouchStarted(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent)
{
	return NativeOnMouseButtonDown(InGeometry, InGestureEvent);
}

FReply UAlphaInventoryWidget::NativeOnTouchMoved(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent)
{
	return NativeOnMouseMove(InGeometry, InGestureEvent);
}

FReply UAlphaInventoryWidget::NativeOnTouchEnded(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent)
{
	return NativeOnMouseButtonUp(InGeometry, InGestureEvent);
}

void UAlphaInventoryWidget::HandleResumeClicked()
{
	OnResumeRequested.Broadcast();
}

void UAlphaInventoryWidget::HandleCtxInspect()
{
	bContextMenuOpen = false;
	UpdateSelectedItemInspector();
	OnInspectItemRequested.Broadcast(SelectedItemID);
}

void UAlphaInventoryWidget::HandleCtxEquip()
{
	if (!OwnerPlayer.IsValid())
	{
		return;
	}
	if (SelectedItemID == TEXT("flashlight"))
	{
		OwnerPlayer->ToggleFlashlight();
	}
	else if (SelectedItemID == TEXT("map"))
	{
		SelectTab(1);
	}
	bContextMenuOpen = false;
	UpdateSelectedItemInspector();
}

void UAlphaInventoryWidget::HandleCtxMove()
{
	bMoveModeActive = true;
	bContextMenuOpen = false;
	RebuildAttacheGrid();
	UpdateSelectedItemInspector();
}

void UAlphaInventoryWidget::HandleCtxRotate()
{
	if (OwnerPlayer.IsValid())
	{
		if (UAlphaInventoryComponent* Inv = OwnerPlayer->GetInventoryComponent())
		{
			Inv->TryRotateItem(SelectedItemID);
		}
	}
	RebuildAttacheGrid();
	UpdateSelectedItemInspector();
}

void UAlphaInventoryWidget::HandleCtxDiscard()
{
	if (!OwnerPlayer.IsValid())
	{
		return;
	}
	if (UAlphaInventoryComponent* Inv = OwnerPlayer->GetInventoryComponent())
	{
		FAlphaInventoryItem Item;
		if (Inv->FindItem(SelectedItemID, Item) && Item.Category == EAlphaItemCategory::Consumable)
		{
			Inv->RemoveItem(SelectedItemID);
		}
		else
		{
			OwnerPlayer->NotifyHudMessage(FText::FromString(TEXT("No puedes descartar un objeto clave del expediente.")));
		}
	}
	bContextMenuOpen = false;
	RebuildAttacheGrid();
	UpdateSelectedItemInspector();
}

void UAlphaInventoryWidget::ApplyConsoleCommand(const FString& Command)
{
	if (UWorld* World = GetWorld())
	{
		UKismetSystemLibrary::ExecuteConsoleCommand(World, Command);
	}
}

void UAlphaInventoryWidget::ApplyMobileGraphicsPreset(int32 PresetIndex)
{
	ActivePreset = FMath::Clamp(PresetIndex, 0, 2);
	if (ActivePreset == 0)
	{
		ApplyConsoleCommand(TEXT("sg.EffectsQuality 0"));
		ApplyConsoleCommand(TEXT("r.MobileMSAA 1"));
		ApplyConsoleCommand(TEXT("r.Fog 1"));
	}
	else if (ActivePreset == 1)
	{
		ApplyConsoleCommand(TEXT("sg.EffectsQuality 1"));
		ApplyConsoleCommand(TEXT("r.MobileMSAA 2"));
		ApplyConsoleCommand(TEXT("r.Fog 1"));
	}
	else
	{
		ApplyConsoleCommand(TEXT("sg.EffectsQuality 2"));
		ApplyConsoleCommand(TEXT("r.MobileMSAA 4"));
		ApplyConsoleCommand(TEXT("r.Fog 1"));
	}
	RefreshAllTabs();
}

void UAlphaInventoryWidget::HandleToggleFlashlightShadows()
{
	bFlashlightShadowsEnabled = !bFlashlightShadowsEnabled;
	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->SetFlashlightShadowsEnabled(bFlashlightShadowsEnabled);
	}
	RefreshAllTabs();
}

void UAlphaInventoryWidget::HandleToggleBloom()
{
	bBloomEnabled = !bBloomEnabled;
	ApplyConsoleCommand(bBloomEnabled ? TEXT("r.DefaultFeature.Bloom 1") : TEXT("r.DefaultFeature.Bloom 0"));
	RefreshAllTabs();
}

void UAlphaInventoryWidget::HandleToggleFilmGrain()
{
	bFilmGrainEnabled = !bFilmGrainEnabled;
	if (BackdropFilmGrain)
	{
		BackdropFilmGrain->SetOpacity(bFilmGrainEnabled ? 1.0f : 0.92f);
	}
	RefreshAllTabs();
}

void UAlphaInventoryWidget::HandleToggleFps()
{
	bShowFpsEnabled = !bShowFpsEnabled;
	OnFpsVisibilityChanged.Broadcast(bShowFpsEnabled);
	RefreshAllTabs();
}
