#include "AlphaInspectModalWidget.h"
#include "AlphaPreviewStage.h"
#include "Blueprint/WidgetTree.h"
#include "Components/Border.h"
#include "Components/Button.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/Image.h"
#include "Components/TextBlock.h"
#include "Engine/TextureRenderTarget2D.h"
#include "Styling/CoreStyle.h"

void UAlphaInspectModalWidget::NativeOnInitialized()
{
	Super::NativeOnInitialized();
	EnsureDefaultLayout();
}

void UAlphaInspectModalWidget::EnsureDefaultLayout()
{
	if (bLayoutBuilt || !WidgetTree)
	{
		return;
	}

	UCanvasPanel* Root = Cast<UCanvasPanel>(WidgetTree->RootWidget);
	if (!Root)
	{
		Root = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass(), TEXT("InspectRoot"));
		WidgetTree->RootWidget = Root;
	}

	UBorder* Backdrop = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass(), TEXT("InspectBackdrop"));
	Backdrop->SetBrushColor(FLinearColor(0.012f, 0.015f, 0.015f, 0.96f));
	if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(Backdrop))
	{
		Slot->SetAnchors(FAnchors(0.0f, 0.0f, 1.0f, 1.0f));
		Slot->SetOffsets(FMargin(0.0f));
	}

	if (!PreviewImage)
	{
		PreviewImage = WidgetTree->ConstructWidget<UImage>(UImage::StaticClass(), TEXT("PreviewImage"));
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(PreviewImage))
		{
			Slot->SetAnchors(FAnchors(0.18f, 0.12f, 0.82f, 0.74f));
			Slot->SetOffsets(FMargin(0.0f));
		}
	}

	if (!TitleText)
	{
		TitleText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("TitleText"));
		TitleText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 20));
		TitleText->SetColorAndOpacity(FSlateColor(FLinearColor(0.96f, 0.92f, 0.82f, 1.0f)));
		TitleText->SetJustification(ETextJustify::Center);
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(TitleText))
		{
			Slot->SetAnchors(FAnchors(0.15f, 0.03f, 0.85f, 0.11f));
			Slot->SetOffsets(FMargin(0.0f));
		}
	}

	if (!DescriptionText)
	{
		DescriptionText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("DescriptionText"));
		DescriptionText->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", 14));
		DescriptionText->SetColorAndOpacity(FSlateColor(FLinearColor(0.84f, 0.81f, 0.74f, 0.95f)));
		DescriptionText->SetJustification(ETextJustify::Center);
		DescriptionText->SetAutoWrapText(true);
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(DescriptionText))
		{
			Slot->SetAnchors(FAnchors(0.14f, 0.76f, 0.86f, 0.86f));
			Slot->SetOffsets(FMargin(0.0f));
		}
	}

	if (!SecretClueText)
	{
		SecretClueText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), TEXT("SecretClueText"));
		SecretClueText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 14));
		SecretClueText->SetColorAndOpacity(FSlateColor(FLinearColor(0.98f, 0.74f, 0.34f, 1.0f)));
		SecretClueText->SetJustification(ETextJustify::Center);
		SecretClueText->SetAutoWrapText(true);
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(SecretClueText))
		{
			Slot->SetAnchors(FAnchors(0.14f, 0.87f, 0.86f, 0.97f));
			Slot->SetOffsets(FMargin(0.0f));
		}
	}

	auto MakeActionBtn = [&](TObjectPtr<UButton>& OutBtn, const FString& Name, const FString& Label, const FVector2D& Pos)
	{
		if (OutBtn)
		{
			return;
		}
		OutBtn = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass(), FName(*Name));
		OutBtn->SetBackgroundColor(FLinearColor(0.12f, 0.13f, 0.13f, 0.90f));
		UTextBlock* Lbl = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass(), FName(*(Name + TEXT("_Lbl"))));
		Lbl->SetText(FText::FromString(Label));
		Lbl->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 13));
		Lbl->SetColorAndOpacity(FSlateColor(FLinearColor(0.94f, 0.91f, 0.84f, 1.0f)));
		OutBtn->AddChild(Lbl);
		if (UCanvasPanelSlot* Slot = Root->AddChildToCanvas(OutBtn))
		{
			Slot->SetAnchors(FAnchors(1.0f, 0.0f, 1.0f, 0.0f));
			Slot->SetPosition(Pos);
			Slot->SetSize(FVector2D(128.0f, 40.0f));
		}
	};

	MakeActionBtn(BtnClose, TEXT("BtnClose"), TEXT("CERRAR"), FVector2D(-148.0f, 20.0f));
	MakeActionBtn(BtnZoomIn, TEXT("BtnZoomIn"), TEXT("ACERCAR +"), FVector2D(-148.0f, 74.0f));
	MakeActionBtn(BtnZoomOut, TEXT("BtnZoomOut"), TEXT("ALEJAR -"), FVector2D(-148.0f, 124.0f));

	if (BtnClose)   { BtnClose->OnClicked.AddDynamic(this, &UAlphaInspectModalWidget::HandleClose); }
	if (BtnZoomIn)  { BtnZoomIn->OnClicked.AddDynamic(this, &UAlphaInspectModalWidget::HandleZoomIn); }
	if (BtnZoomOut) { BtnZoomOut->OnClicked.AddDynamic(this, &UAlphaInspectModalWidget::HandleZoomOut); }

	bLayoutBuilt = true;
}

void UAlphaInspectModalWidget::OpenItemInspection(const FAlphaInventoryItem& Item, AAlphaPreviewStage* InPreviewStage)
{
	EnsureDefaultLayout();
	CurrentItem = Item;
	PreviewStage = InPreviewStage;
	bSecretRevealed = false;
	ActiveTouches.Empty();
	LastPinchDist = 0.0f;

	if (TitleText)
	{
		TitleText->SetText(FText::Format(FText::FromString(TEXT("INSPECCIONAR 3D — {0}")), Item.DisplayName));
	}
	if (DescriptionText)
	{
		DescriptionText->SetText(Item.Description);
	}
	if (SecretClueText)
	{
		SecretClueText->SetText(FText::FromString(TEXT("Arrastra para girar 360° y revisar el reverso del objeto...")));
		SecretClueText->SetColorAndOpacity(FSlateColor(FLinearColor(0.68f, 0.66f, 0.60f, 0.85f)));
	}

	if (PreviewStage.IsValid())
	{
		PreviewStage->SetupForInspectMesh(Item.InspectMeshPath, 1.15f);
		PreviewStage->SetCaptureActive(true);
		if (PreviewImage && PreviewStage->GetRenderTarget())
		{
			FSlateBrush Brush;
			Brush.SetResourceObject(PreviewStage->GetRenderTarget());
			Brush.ImageSize = FVector2D(640.0f, 640.0f);
			PreviewImage->SetBrush(Brush);
		}
	}

	SetVisibility(ESlateVisibility::Visible);
}

void UAlphaInspectModalWidget::CloseInspection()
{
	if (PreviewStage.IsValid())
	{
		PreviewStage->SetCaptureActive(false);
	}
	SetVisibility(ESlateVisibility::Collapsed);
	OnInspectClosed.Broadcast();
}

void UAlphaInspectModalWidget::CheckSecretReveal()
{
	if (bSecretRevealed || !PreviewStage.IsValid() || CurrentItem.SecretInspectNote.IsEmpty())
	{
		return;
	}
	if (PreviewStage->IsShowingBackSide())
	{
		bSecretRevealed = true;
		if (SecretClueText)
		{
			SecretClueText->SetText(FText::Format(
				FText::FromString(TEXT("DETALLE OCULTO DESCUBIERTO: {0}")),
				CurrentItem.SecretInspectNote));
			SecretClueText->SetColorAndOpacity(FSlateColor(FLinearColor(0.98f, 0.76f, 0.34f, 1.0f)));
		}
	}
}

FReply UAlphaInspectModalWidget::NativeOnMouseButtonDown(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent)
{
	bDragging = true;
	LastPointerPos = InMouseEvent.GetScreenSpacePosition();
	return FReply::Handled();
}

FReply UAlphaInspectModalWidget::NativeOnMouseButtonUp(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent)
{
	bDragging = false;
	return FReply::Handled();
}

FReply UAlphaInspectModalWidget::NativeOnMouseMove(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent)
{
	if (!bDragging || !PreviewStage.IsValid())
	{
		return FReply::Unhandled();
	}
	const FVector2D Cur = InMouseEvent.GetScreenSpacePosition();
	const FVector2D Delta = Cur - LastPointerPos;
	LastPointerPos = Cur;
	PreviewStage->AddRotationDelta(Delta.X * 0.65f, -Delta.Y * 0.55f, true);
	CheckSecretReveal();
	return FReply::Handled();
}

FReply UAlphaInspectModalWidget::NativeOnTouchStarted(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent)
{
	const uint32 Id = InGestureEvent.GetPointerIndex();
	ActiveTouches.Add(Id, InGestureEvent.GetScreenSpacePosition());
	if (ActiveTouches.Num() == 2)
	{
		TArray<FVector2D> Pts;
		ActiveTouches.GenerateValueArray(Pts);
		LastPinchDist = FVector2D::Distance(Pts[0], Pts[1]);
	}
	return FReply::Handled();
}

FReply UAlphaInspectModalWidget::NativeOnTouchMoved(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent)
{
	if (!PreviewStage.IsValid())
	{
		return FReply::Unhandled();
	}
	const uint32 Id = InGestureEvent.GetPointerIndex();
	const FVector2D Cur = InGestureEvent.GetScreenSpacePosition();
	const FVector2D Prev = ActiveTouches.FindRef(Id);
	ActiveTouches.Add(Id, Cur);

	if (ActiveTouches.Num() >= 2)
	{
		TArray<FVector2D> Pts;
		ActiveTouches.GenerateValueArray(Pts);
		const float Dist = FVector2D::Distance(Pts[0], Pts[1]);
		if (LastPinchDist > 1.0f)
		{
			PreviewStage->AdjustZoom((LastPinchDist - Dist) * 0.25f);
		}
		LastPinchDist = Dist;
	}
	else
	{
		const FVector2D Delta = Cur - Prev;
		PreviewStage->AddRotationDelta(Delta.X * 0.65f, -Delta.Y * 0.55f, true);
		CheckSecretReveal();
	}
	return FReply::Handled();
}

FReply UAlphaInspectModalWidget::NativeOnTouchEnded(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent)
{
	ActiveTouches.Remove(InGestureEvent.GetPointerIndex());
	if (ActiveTouches.Num() < 2)
	{
		LastPinchDist = 0.0f;
	}
	return FReply::Handled();
}

void UAlphaInspectModalWidget::HandleZoomIn()
{
	if (PreviewStage.IsValid()) { PreviewStage->AdjustZoom(-14.0f); }
}

void UAlphaInspectModalWidget::HandleZoomOut()
{
	if (PreviewStage.IsValid()) { PreviewStage->AdjustZoom(14.0f); }
}

void UAlphaInspectModalWidget::HandleClose()
{
	CloseInspection();
}
