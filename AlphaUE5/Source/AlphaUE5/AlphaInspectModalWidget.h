#pragma once

#include "CoreMinimal.h"
#include "Blueprint/UserWidget.h"
#include "AlphaInventoryComponent.h"
#include "AlphaInspectModalWidget.generated.h"

class AAlphaPreviewStage;
class UImage;
class UTextBlock;
class UButton;

DECLARE_DYNAMIC_MULTICAST_DELEGATE(FOnAlphaInspectClosed);

/**
 * Modal de inspección 3D 360° estilo Resident Evil:
 * - Rotación táctil/ratón libre en 2 ejes sobre AAlphaPreviewStage.
 * - Zoom con botones (+ / -) y gesto táctil de pellizco (pinch).
 * - Detección automática del reverso (>135°) para revelar pistas ocultas
 *   (SM_InspectFlashlight, SM_InspectSlip407, SM_PocketRadio, SM_KeyItem).
 */
UCLASS(Blueprintable)
class ALPHAUE5_API UAlphaInspectModalWidget : public UUserWidget
{
	GENERATED_BODY()

public:
	UFUNCTION(BlueprintCallable, Category = "Alpha|Inspect")
	void OpenItemInspection(const FAlphaInventoryItem& Item, AAlphaPreviewStage* InPreviewStage);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Inspect")
	void CloseInspection();

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaInspectClosed OnInspectClosed;

protected:
	virtual void NativeOnInitialized() override;
	virtual FReply NativeOnMouseButtonDown(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent) override;
	virtual FReply NativeOnMouseButtonUp(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent) override;
	virtual FReply NativeOnMouseMove(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent) override;
	virtual FReply NativeOnTouchStarted(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent) override;
	virtual FReply NativeOnTouchMoved(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent) override;
	virtual FReply NativeOnTouchEnded(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent) override;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UImage> PreviewImage;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> TitleText;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> DescriptionText;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> SecretClueText;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UButton> BtnZoomIn;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UButton> BtnZoomOut;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UButton> BtnClose;

private:
	void EnsureDefaultLayout();
	void CheckSecretReveal();

	UFUNCTION()
	void HandleZoomIn();

	UFUNCTION()
	void HandleZoomOut();

	UFUNCTION()
	void HandleClose();

	UPROPERTY()
	TWeakObjectPtr<AAlphaPreviewStage> PreviewStage;

	FAlphaInventoryItem CurrentItem;
	bool bSecretRevealed = false;
	bool bDragging = false;
	bool bLayoutBuilt = false;
	FVector2D LastPointerPos = FVector2D::ZeroVector;
	TMap<uint32, FVector2D> ActiveTouches;
	float LastPinchDist = 0.0f;
};
