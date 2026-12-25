#include "AlphaHUD.h"
#include "AlphaInspectModalWidget.h"
#include "AlphaInventoryComponent.h"
#include "AlphaInventoryWidget.h"
#include "AlphaPlayerCharacter.h"
#include "AlphaPreviewStage.h"
#include "AlphaTouchHUDWidget.h"
#include "Blueprint/UserWidget.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "UObject/ConstructorHelpers.h"

AAlphaHUD::AAlphaHUD()
{
	TouchHUDWidgetClass = UAlphaTouchHUDWidget::StaticClass();
	InventoryWidgetClass = UAlphaInventoryWidget::StaticClass();
	InspectModalWidgetClass = UAlphaInspectModalWidget::StaticClass();
	PreviewStageClass = AAlphaPreviewStage::StaticClass();

	// Si los WidgetBlueprints headless existen en /Game/UI/, usarlos automáticamente
	static ConstructorHelpers::FClassFinder<UAlphaTouchHUDWidget> WbpHud(TEXT("/Game/UI/WBP_TouchHUD"));
	if (WbpHud.Succeeded())
	{
		TouchHUDWidgetClass = WbpHud.Class;
	}

	static ConstructorHelpers::FClassFinder<UAlphaInventoryWidget> WbpInv(TEXT("/Game/UI/WBP_InventoryMenu"));
	if (WbpInv.Succeeded())
	{
		InventoryWidgetClass = WbpInv.Class;
	}

	static ConstructorHelpers::FClassFinder<UAlphaInspectModalWidget> WbpInspect(TEXT("/Game/UI/WBP_InspectModal"));
	if (WbpInspect.Succeeded())
	{
		InspectModalWidgetClass = WbpInspect.Class;
	}

	static ConstructorHelpers::FClassFinder<AAlphaPreviewStage> BpStage(TEXT("/Game/UI/BP_MateoPreviewStage"));
	if (BpStage.Succeeded())
	{
		PreviewStageClass = BpStage.Class;
	}
}

void AAlphaHUD::BeginPlay()
{
	Super::BeginPlay();

	APlayerController* PC = GetOwningPlayerController();
	if (!PC)
	{
		return;
	}

	CachedPlayer = Cast<AAlphaPlayerCharacter>(PC->GetPawn());
	EnsurePreviewStages();

	if (TouchHUDWidgetClass)
	{
		TouchHUDWidget = CreateWidget<UAlphaTouchHUDWidget>(PC, TouchHUDWidgetClass);
		if (TouchHUDWidget)
		{
			TouchHUDWidget->AddToViewport(10);
			TouchHUDWidget->BindToPlayer(CachedPlayer.Get());
		}
	}

	if (InventoryWidgetClass)
	{
		InventoryWidget = CreateWidget<UAlphaInventoryWidget>(PC, InventoryWidgetClass);
		if (InventoryWidget)
		{
			InventoryWidget->AddToViewport(20);
			InventoryWidget->SetVisibility(ESlateVisibility::Collapsed);
			InventoryWidget->InitializeInventoryUI(CachedPlayer.Get(), MateoPreviewStage);
			InventoryWidget->OnResumeRequested.AddDynamic(this, &AAlphaHUD::HandleResumeFromInventory);
			InventoryWidget->OnInspectItemRequested.AddDynamic(this, &AAlphaHUD::HandleInspectRequested);
			InventoryWidget->OnFpsVisibilityChanged.AddDynamic(this, &AAlphaHUD::HandleFpsVisibilityChanged);
		}
	}

	if (InspectModalWidgetClass)
	{
		InspectModalWidget = CreateWidget<UAlphaInspectModalWidget>(PC, InspectModalWidgetClass);
		if (InspectModalWidget)
		{
			InspectModalWidget->AddToViewport(30);
			InspectModalWidget->SetVisibility(ESlateVisibility::Collapsed);
			InspectModalWidget->OnInspectClosed.AddDynamic(this, &AAlphaHUD::HandleInspectClosed);
		}
	}

	if (CachedPlayer.IsValid())
	{
		BindPlayerDelegates(CachedPlayer.Get());
	}

	ShowNarrativeNotice(
		FText::FromString(TEXT("03:17 — El reloj del pabellon esta detenido. Tu radio 88.7 capta un eco leve...")),
		5.5f);
}

void AAlphaHUD::EnsurePreviewStages()
{
	UWorld* World = GetWorld();
	if (!World)
	{
		return;
	}

	FActorSpawnParameters Params;
	Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;

	if (!MateoPreviewStage)
	{
		TSubclassOf<AAlphaPreviewStage> StageClass = PreviewStageClass ? PreviewStageClass : TSubclassOf<AAlphaPreviewStage>(AAlphaPreviewStage::StaticClass());
		MateoPreviewStage = World->SpawnActor<AAlphaPreviewStage>(StageClass, FVector(0.0f, 0.0f, -5000.0f), FRotator::ZeroRotator, Params);
		if (MateoPreviewStage)
		{
			MateoPreviewStage->SetupForMateo();
			MateoPreviewStage->SetCaptureActive(false);
		}
	}

	if (!InspectPreviewStage)
	{
		InspectPreviewStage = World->SpawnActor<AAlphaPreviewStage>(AAlphaPreviewStage::StaticClass(), FVector(2000.0f, 0.0f, -5000.0f), FRotator::ZeroRotator, Params);
		if (InspectPreviewStage)
		{
			InspectPreviewStage->SetCaptureActive(false);
		}
	}
}

void AAlphaHUD::BindPlayerDelegates(AAlphaPlayerCharacter* Player)
{
	if (!Player)
	{
		return;
	}
	Player->OnInteractionPromptChanged.AddDynamic(this, &AAlphaHUD::HandlePromptChanged);
	Player->OnHudMessage.AddDynamic(this, &AAlphaHUD::HandleHudMessage);
	Player->OnFlashlightToggled.AddDynamic(this, &AAlphaHUD::HandleFlashlightToggled);

	if (UAlphaInventoryComponent* Inv = Player->GetInventoryComponent())
	{
		Inv->OnKeyCollected.AddDynamic(this, &AAlphaHUD::HandleKeyCollected);
		Inv->OnNorthGateReady.AddDynamic(this, &AAlphaHUD::HandleNorthGateReady);
	}
}

void AAlphaHUD::ToggleInventoryMenu()
{
	if (bInspectOpen)
	{
		CloseInspectModal();
		return;
	}

	APlayerController* PC = GetOwningPlayerController();
	if (!PC)
	{
		return;
	}

	bInventoryOpen = !bInventoryOpen;

	if (TouchHUDWidget)
	{
		TouchHUDWidget->SetVisibility(bInventoryOpen ? ESlateVisibility::Collapsed : ESlateVisibility::Visible);
	}
	if (InventoryWidget)
	{
		InventoryWidget->SetVisibility(bInventoryOpen ? ESlateVisibility::Visible : ESlateVisibility::Collapsed);
		if (bInventoryOpen)
		{
			InventoryWidget->RefreshAllTabs();
			InventoryWidget->SelectTab(0);
		}
	}
	if (MateoPreviewStage)
	{
		MateoPreviewStage->SetCaptureActive(bInventoryOpen);
	}

	UGameplayStatics::SetGamePaused(this, bInventoryOpen);
	PC->SetShowMouseCursor(bInventoryOpen);
	if (bInventoryOpen)
	{
		FInputModeGameAndUI Mode;
		Mode.SetHideCursorDuringCapture(false);
		PC->SetInputMode(Mode);
	}
	else
	{
		PC->SetInputMode(FInputModeGameOnly());
	}
}

void AAlphaHUD::OpenInspectModal(FName ItemID)
{
	if (!InspectModalWidget || !CachedPlayer.IsValid())
	{
		return;
	}
	UAlphaInventoryComponent* Inv = CachedPlayer->GetInventoryComponent();
	if (!Inv)
	{
		return;
	}

	FAlphaInventoryItem Item;
	if (!Inv->FindItem(ItemID, Item))
	{
		return;
	}

	bInspectOpen = true;
	if (MateoPreviewStage)
	{
		MateoPreviewStage->SetCaptureActive(false);
	}
	InspectModalWidget->OpenItemInspection(Item, InspectPreviewStage);
}

void AAlphaHUD::CloseInspectModal()
{
	if (!bInspectOpen)
	{
		return;
	}
	bInspectOpen = false;
	if (InspectModalWidget)
	{
		InspectModalWidget->CloseInspection();
	}
	if (MateoPreviewStage && bInventoryOpen)
	{
		MateoPreviewStage->SetCaptureActive(true);
	}
}

void AAlphaHUD::ShowNarrativeNotice(const FText& Message, float Duration)
{
	if (TouchHUDWidget)
	{
		TouchHUDWidget->ShowNarrativeMessage(Message, Duration);
	}
}

void AAlphaHUD::HandlePromptChanged(const FText& NewPrompt)
{
	if (TouchHUDWidget)
	{
		TouchHUDWidget->SetInteractionPrompt(NewPrompt);
	}
}

void AAlphaHUD::HandleHudMessage(const FText& Message, float Duration)
{
	ShowNarrativeNotice(Message, Duration);
}

void AAlphaHUD::HandleFlashlightToggled(bool bIsOn)
{
	if (TouchHUDWidget)
	{
		TouchHUDWidget->SetFlashlightState(bIsOn);
	}
}

void AAlphaHUD::HandleKeyCollected(FName KeyID)
{
	if (CachedPlayer.IsValid() && TouchHUDWidget)
	{
		if (UAlphaInventoryComponent* Inv = CachedPlayer->GetInventoryComponent())
		{
			TouchHUDWidget->SetObjectiveText(Inv->GetCurrentObjective());
		}
	}
	// Al recoger una llave, abrir inspección 3D al estilo Resident Evil
	if (!bInventoryOpen)
	{
		ToggleInventoryMenu();
	}
	OpenInspectModal(KeyID);
}

void AAlphaHUD::HandleNorthGateReady()
{
	ShowNarrativeNotice(
		FText::FromString(TEXT("Reuniste ambas Llaves Maestras. Ya puedes abrir la Reja Norte hacia el Patio de Ceniza.")),
		6.0f);
}

void AAlphaHUD::HandleResumeFromInventory()
{
	if (bInventoryOpen)
	{
		ToggleInventoryMenu();
	}
}

void AAlphaHUD::HandleInspectRequested(FName ItemID)
{
	OpenInspectModal(ItemID);
}

void AAlphaHUD::HandleInspectClosed()
{
	bInspectOpen = false;
	if (MateoPreviewStage && bInventoryOpen)
	{
		MateoPreviewStage->SetCaptureActive(true);
	}
}

void AAlphaHUD::HandleFpsVisibilityChanged(bool bShowFps)
{
	if (TouchHUDWidget)
	{
		TouchHUDWidget->SetShowFPS(bShowFps);
	}
}
