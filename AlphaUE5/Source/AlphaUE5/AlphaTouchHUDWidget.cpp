#include "AlphaTouchHUDWidget.h"
#include "AlphaHUD.h"
#include "AlphaInventoryComponent.h"
#include "AlphaPlayerCharacter.h"
#include "Blueprint/WidgetTree.h"
#include "Components/Border.h"
#include "Components/Button.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/TextBlock.h"
#include "GameFramework/PlayerController.h"
#include "Styling/CoreStyle.h"

void UAlphaTouchHUDWidget::NativeOnInitialized()
{
	Super::NativeOnInitialized();
	EnsureDefaultLayout();
	WireButtonDelegates();
}

void UAlphaTouchHUDWidget::NativeConstruct()
{
	Super::NativeConstruct();
	EnsureDefaultLayout();
	WireButtonDelegates();
}

UButton* UAlphaTouchHUDWidget::CreateTouchButton(
	UCanvasPanel* Root, const FString& Name, const FString& Label,
	const FVector2D& AnchorMinMax, const FVector2D& OffsetPos, const FVector2D& BtnSize,
	const FLinearColor& BgColor)
{
	UButton* Btn = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass(), FName(*Name));
	Btn->SetBackgroundColor(BgColor);
	Btn->SetClickMethod(EButtonClickMethod::PreciseClick);
	Btn->SetTouchMethod(EButtonTouchMethod::Down);

	UTextBlock* Txt = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), FName(*(Name + TEXT("_Lbl"))));
	Txt->SetText(FText::FromString(Label));
	Txt->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 14));
	Txt->SetColorAndOpacity(FSlateColor(FLinearColor(0.94f, 0.91f, 0.84f, 1.0f)));
	Btn->AddChild(Txt);

	if (Name == TEXT("BtnFlashlight"))
	{
		FlashlightBtnLabel = Txt;
	}

	if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(Btn))
	{
		Slot->SetAnchors(FAnchors(AnchorMinMax.X, AnchorMinMax.Y, AnchorMinMax.X, AnchorMinMax.Y));
		Slot->SetPosition(OffsetPos);
		Slot->SetSize(BtnSize);
	}
	return Btn;
}

void UAlphaTouchHUDWidget::EnsureDefaultLayout()
{
	if (bLayoutBuilt || !WidgetTree)
	{
		return;
	}

	UCanvasPanel* Root = Cast<UCanvasPanel>(WidgetTree->RootWidget);
	if (!Root)
	{
		Root = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("TouchHUDRoot"));
		WidgetTree->RootWidget = Root;
	}

	if (!ReticleDot)
	{
		ReticleDot = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("ReticleDot"));
		ReticleDot->SetBrushColor(FLinearColor(0.88f, 0.86f, 0.78f, 0.55f));
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(ReticleDot))
		{
			Slot->SetAnchors(FAnchors(0.5f, 0.5f, 0.5f, 0.5f));
			Slot->SetAlignment(FVector2D(0.5f, 0.5f));
			Slot->SetSize(FVector2D(6.0f, 6.0f));
		}
	}

	if (!PromptText)
	{
		PromptText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("PromptText"));
		PromptText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 16));
		PromptText->SetColorAndOpacity(FSlateColor(FLinearColor(0.96f, 0.92f, 0.80f, 0.96f)));
		PromptText->SetJustification(ETextJustify::Center);
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(PromptText))
		{
			Slot->SetAnchors(FAnchors(0.5f, 0.74f, 0.5f, 0.74f));
			Slot->SetAlignment(FVector2D(0.5f, 0.5f));
			Slot->SetSize(FVector2D(520.0f, 32.0f));
		}
	}

	if (!NarrativeToastText)
	{
		NarrativeToastText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("NarrativeToastText"));
		NarrativeToastText->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 15));
		NarrativeToastText->SetColorAndOpacity(FSlateColor(FLinearColor(0.95f, 0.82f, 0.62f, 0.96f)));
		NarrativeToastText->SetJustification(ETextJustify::Center);
		NarrativeToastText->SetAutoWrapText(true);
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(NarrativeToastText))
		{
			Slot->SetAnchors(FAnchors(0.5f, 0.84f, 0.5f, 0.84f));
			Slot->SetAlignment(FVector2D(0.5f, 0.5f));
			Slot->SetSize(FVector2D(680.0f, 52.0f));
		}
	}

	if (!ObjectiveTextBlock)
	{
		ObjectiveTextBlock = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("ObjectiveTextBlock"));
		ObjectiveTextBlock->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 13));
		ObjectiveTextBlock->SetColorAndOpacity(FSlateColor(FLinearColor(0.86f, 0.84f, 0.76f, 0.88f)));
		ObjectiveTextBlock->SetText(FText::FromString(TEXT("Objetivo: Explora Enfermeria y Archivos")));
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(ObjectiveTextBlock))
		{
			Slot->SetAnchors(FAnchors(0.0f, 0.0f, 0.0f, 0.0f));
			Slot->SetPosition(FVector2D(26.0f, 20.0f));
			Slot->SetSize(FVector2D(520.0f, 26.0f));
		}
	}

	if (!RadioIndicatorText)
	{
		RadioIndicatorText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("RadioIndicatorText"));
		RadioIndicatorText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 12));
		RadioIndicatorText->SetColorAndOpacity(FSlateColor(FLinearColor(0.62f, 0.72f, 0.66f, 0.80f)));
		RadioIndicatorText->SetText(FText::FromString(TEXT("● RADIO 88.7 MHz: SILENCIO")));
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(RadioIndicatorText))
		{
			Slot->SetAnchors(FAnchors(0.0f, 0.0f, 0.0f, 0.0f));
			Slot->SetPosition(FVector2D(26.0f, 48.0f));
			Slot->SetSize(FVector2D(340.0f, 22.0f));
		}
	}

	if (!FpsTextBlock)
	{
		FpsTextBlock = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("FpsTextBlock"));
		FpsTextBlock->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 12));
		FpsTextBlock->SetColorAndOpacity(FSlateColor(FLinearColor(0.75f, 0.82f, 0.76f, 0.78f)));
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(FpsTextBlock))
		{
			Slot->SetAnchors(FAnchors(1.0f, 0.0f, 1.0f, 0.0f));
			Slot->SetPosition(FVector2D(-364.0f, 24.0f));
			Slot->SetSize(FVector2D(96.0f, 22.0f));
		}
	}

	// Botones táctiles en esquina inferior derecha (Interactuar, Linterna, Correr, Maletín)
	if (!BtnInteract)
	{
		BtnInteract = CreateTouchButton(Root, TEXT("BtnInteract"), TEXT("USAR"),
			FVector2D(1.0f, 1.0f), FVector2D(-178.0f, -186.0f), FVector2D(138.0f, 58.0f),
			FLinearColor(0.24f, 0.14f, 0.11f, 0.86f));
		BtnInteract->SetVisibility(ESlateVisibility::Collapsed);
	}
	if (!BtnSprint)
	{
		BtnSprint = CreateTouchButton(Root, TEXT("BtnSprint"), TEXT("CORRER"),
			FVector2D(1.0f, 1.0f), FVector2D(-296.0f, -108.0f), FVector2D(124.0f, 56.0f),
			FLinearColor(0.09f, 0.11f, 0.10f, 0.76f));
	}
	if (!BtnFlashlight)
	{
		BtnFlashlight = CreateTouchButton(Root, TEXT("BtnFlashlight"), TEXT("LUZ: ON"),
			FVector2D(1.0f, 1.0f), FVector2D(-160.0f, -108.0f), FVector2D(124.0f, 56.0f),
			FLinearColor(0.11f, 0.12f, 0.10f, 0.78f));
	}
	if (!BtnInventory)
	{
		BtnInventory = CreateTouchButton(Root, TEXT("BtnInventory"), TEXT("MALETIN"),
			FVector2D(1.0f, 0.0f), FVector2D(-132.0f, 18.0f), FVector2D(112.0f, 44.0f),
			FLinearColor(0.16f, 0.12f, 0.10f, 0.88f));
	}
	if (!BtnSettings)
	{
		BtnSettings = CreateTouchButton(Root, TEXT("BtnSettings"), TEXT("AJUSTES"),
			FVector2D(1.0f, 0.0f), FVector2D(-256.0f, 18.0f), FVector2D(112.0f, 44.0f),
			FLinearColor(0.11f, 0.13f, 0.14f, 0.88f));
	}

	bLayoutBuilt = true;
}

void UAlphaTouchHUDWidget::WireButtonDelegates()
{
	if (bButtonsWired)
	{
		return;
	}
	if (BtnInteract)
	{
		BtnInteract->OnClicked.AddDynamic(this, &UAlphaTouchHUDWidget::HandleInteractClicked);
	}
	if (BtnFlashlight)
	{
		BtnFlashlight->OnClicked.AddDynamic(this, &UAlphaTouchHUDWidget::HandleFlashlightClicked);
	}
	if (BtnSprint)
	{
		BtnSprint->OnPressed.AddDynamic(this, &UAlphaTouchHUDWidget::HandleSprintPressed);
		BtnSprint->OnReleased.AddDynamic(this, &UAlphaTouchHUDWidget::HandleSprintReleased);
	}
	if (BtnInventory)
	{
		BtnInventory->OnClicked.AddDynamic(this, &UAlphaTouchHUDWidget::HandleInventoryClicked);
	}
	if (BtnSettings)
	{
		BtnSettings->OnClicked.AddDynamic(this, &UAlphaTouchHUDWidget::HandleSettingsClicked);
	}
	bButtonsWired = true;
}

void UAlphaTouchHUDWidget::BindToPlayer(AAlphaPlayerCharacter* InPlayer)
{
	OwnerPlayer = InPlayer;
	if (InPlayer)
	{
		SetFlashlightState(InPlayer->IsFlashlightOn());
		if (UAlphaInventoryComponent* Inv = InPlayer->GetInventoryComponent())
		{
			SetObjectiveText(Inv->GetCurrentObjective());
		}
	}
}

void UAlphaTouchHUDWidget::SetInteractionPrompt(const FText& NewPrompt)
{
	const bool bHasPrompt = !NewPrompt.IsEmpty();
	if (PromptText)
	{
		PromptText->SetText(NewPrompt);
	}
	if (BtnInteract)
	{
		BtnInteract->SetVisibility(bHasPrompt ? ESlateVisibility::Visible : ESlateVisibility::Collapsed);
	}
	if (ReticleDot)
	{
		if (UCanvasPanelSlot* Slot = Cast<UCanvasPanelSlot>(ReticleDot->Slot))
		{
			Slot->SetSize(bHasPrompt ? FVector2D(12.0f, 12.0f) : FVector2D(6.0f, 6.0f));
		}
		ReticleDot->SetBrushColor(bHasPrompt
			? FLinearColor(0.98f, 0.78f, 0.36f, 0.96f)
			: FLinearColor(0.88f, 0.86f, 0.78f, 0.52f));
	}
}

void UAlphaTouchHUDWidget::ShowNarrativeMessage(const FText& Message, float Duration)
{
	if (NarrativeToastText)
	{
		NarrativeToastText->SetText(Message);
		NarrativeToastText->SetVisibility(ESlateVisibility::Visible);
	}
	NarrativeTimer = FMath::Max(0.5f, Duration);
}

void UAlphaTouchHUDWidget::SetFlashlightState(bool bIsOn)
{
	if (FlashlightBtnLabel)
	{
		FlashlightBtnLabel->SetText(FText::FromString(bIsOn ? TEXT("LUZ: ON") : TEXT("LUZ: OFF")));
	}
}

void UAlphaTouchHUDWidget::SetObjectiveText(const FText& ObjectiveText)
{
	if (ObjectiveTextBlock)
	{
		ObjectiveTextBlock->SetText(FText::Format(FText::FromString(TEXT("Objetivo: {0}")), ObjectiveText));
	}
}

void UAlphaTouchHUDWidget::SetRadioAnomalyStrength(float Strength01)
{
	RadioAnomalyStrength = FMath::Clamp(Strength01, 0.0f, 1.0f);
}

void UAlphaTouchHUDWidget::SetShowFPS(bool bShow)
{
	bShowFpsCounter = bShow;
	if (FpsTextBlock)
	{
		FpsTextBlock->SetVisibility(bShow ? ESlateVisibility::Visible : ESlateVisibility::Collapsed);
	}
}

void UAlphaTouchHUDWidget::NativeTick(const FGeometry& MyGeometry, float InDeltaTime)
{
	Super::NativeTick(MyGeometry, InDeltaTime);

	if (NarrativeTimer > 0.0f)
	{
		NarrativeTimer -= InDeltaTime;
		if (NarrativeTimer <= 0.0f && NarrativeToastText)
		{
			NarrativeToastText->SetText(FText::GetEmpty());
			NarrativeToastText->SetVisibility(ESlateVisibility::Collapsed);
		}
	}

	if (bShowFpsCounter && FpsTextBlock && InDeltaTime > KINDA_SMALL_NUMBER)
	{
		FpsSmooth = FMath::Lerp(FpsSmooth, 1.0f / InDeltaTime, 0.1f);
		FpsTextBlock->SetText(FText::FromString(FString::Printf(TEXT("%d FPS"), FMath::RoundToInt(FpsSmooth))));
	}

	if (OwnerPlayer.IsValid())
	{
		SetRadioAnomalyStrength(OwnerPlayer->ComputeRadioAnomalyStrength());
	}

	if (RadioIndicatorText)
	{
		const float TimeSec = GetWorld() ? GetWorld()->GetRealTimeSeconds() : 0.0f;
		if (RadioAnomalyStrength > 0.12f)
		{
			const float Flicker = 0.55f + 0.45f * FMath::Sin(TimeSec * (14.0f + RadioAnomalyStrength * 20.0f));
			const float JitterX = FMath::Sin(TimeSec * 42.0f) * RadioAnomalyStrength * 3.5f;
			RadioIndicatorText->SetRenderTranslation(FVector2D(JitterX, 0.0f));
			RadioIndicatorText->SetColorAndOpacity(FSlateColor(FLinearColor(0.98f, 0.44f, 0.22f, Flicker)));
			RadioIndicatorText->SetText(FText::FromString(FString::Printf(
				TEXT("● RADIO 88.7 MHz: ESTATICA (%d%%)"), FMath::RoundToInt(RadioAnomalyStrength * 100.0f))));
		}
		else
		{
			RadioIndicatorText->SetRenderTranslation(FVector2D::ZeroVector);
			RadioIndicatorText->SetColorAndOpacity(FSlateColor(FLinearColor(0.62f, 0.72f, 0.66f, 0.78f)));
			RadioIndicatorText->SetText(FText::FromString(TEXT("● RADIO 88.7 MHz: SILENCIO")));
		}
	}
}

void UAlphaTouchHUDWidget::HandleInteractClicked()
{
	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->TryInteract();
	}
}

void UAlphaTouchHUDWidget::HandleFlashlightClicked()
{
	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->ToggleFlashlight();
	}
}

void UAlphaTouchHUDWidget::HandleSprintPressed()
{
	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->SetSprinting(true);
	}
}

void UAlphaTouchHUDWidget::HandleSprintReleased()
{
	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->SetSprinting(false);
	}
}

void UAlphaTouchHUDWidget::HandleInventoryClicked()
{
	if (OwnerPlayer.IsValid())
	{
		OwnerPlayer->ToggleInventory();
	}
}

void UAlphaTouchHUDWidget::HandleSettingsClicked()
{
	if (APlayerController* PC = GetOwningPlayer())
	{
		if (AAlphaHUD* Hud = Cast<AAlphaHUD>(PC->GetHUD()))
		{
			Hud->OpenMainMenu(true);
		}
	}
}
