#pragma once

#include "CoreMinimal.h"
#include "Blueprint/UserWidget.h"
#include "AlphaInventoryComponent.h"
#include "AlphaInventoryWidget.generated.h"

class AAlphaPlayerCharacter;
class AAlphaPreviewStage;
class UAlphaBuildingMapWidget;
class UButton;
class UCanvasPanel;
class UImage;
class UTextBlock;
class UVerticalBox;
class UWidgetSwitcher;
class UBorder;

DECLARE_DYNAMIC_MULTICAST_DELEGATE(FOnAlphaInventoryResume);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FOnAlphaInspectRequested, FName, ItemID);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FOnAlphaFpsVisibilityChanged, bool, bShowFps);

/**
 * Menú de pausa/inventario a pantalla completa estilo Resident Evil 4 Remake (4 pestañas):
 * - MALETIN: Cuadrícula metálica 7x4 (28 celdas), iconos 3D, mover/rotar 90°, menú contextual
 *            (Inspeccionar, Equipar, Rotar, Descartar), visor 3D girable de Mateo y monitor ECG en vivo.
 * - MAPA: Plano arquitectónico 1:1 de las 5 salas del Pabellón Alpha (UAlphaBuildingMapWidget).
 * - DOCUMENTOS: Lector de notas recogidas y Expediente #407 (Clara Reyes).
 * - GRAFICOS: Presets móviles (Bajo, Medio, Alto / Niebla Densa), sombras linterna, bloom, grano y FPS.
 */
UCLASS(Blueprintable)
class ALPHAUE5_API UAlphaInventoryWidget : public UUserWidget
{
	GENERATED_BODY()

public:
	UFUNCTION(BlueprintCallable, Category = "Alpha|InventoryUI")
	void InitializeInventoryUI(AAlphaPlayerCharacter* InPlayer, AAlphaPreviewStage* InMateoStage);

	UFUNCTION(BlueprintCallable, Category = "Alpha|InventoryUI")
	void RefreshAllTabs();

	UFUNCTION(BlueprintCallable, Category = "Alpha|InventoryUI")
	void SelectTab(int32 TabIndex);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Graphics")
	void ApplyMobileGraphicsPreset(int32 PresetIndex);

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaInventoryResume OnResumeRequested;

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaInspectRequested OnInspectItemRequested;

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaFpsVisibilityChanged OnFpsVisibilityChanged;

protected:
	virtual void NativeOnInitialized() override;
	virtual void NativeTick(const FGeometry& MyGeometry, float InDeltaTime) override;
	virtual int32 NativePaint(
		const FPaintArgs& Args,
		const FGeometry& AllottedGeometry,
		const FSlateRect& MyCullingRect,
		FSlateWindowElementList& OutDrawElements,
		int32 LayerId,
		const FWidgetStyle& InWidgetStyle,
		bool bParentEnabled) const override;
	virtual FReply NativeOnMouseButtonDown(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent) override;
	virtual FReply NativeOnMouseButtonUp(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent) override;
	virtual FReply NativeOnMouseMove(const FGeometry& InGeometry, const FPointerEvent& InMouseEvent) override;
	virtual FReply NativeOnTouchStarted(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent) override;
	virtual FReply NativeOnTouchMoved(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent) override;
	virtual FReply NativeOnTouchEnded(const FGeometry& InGeometry, const FPointerEvent& InGestureEvent) override;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UWidgetSwitcher> TabSwitcher;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UImage> BackdropFilmGrain;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UImage> MateoPreviewImage;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UCanvasPanel> AttacheGridCanvas;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UBorder> ContextMenuPanel;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> SelectedItemTitle;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> SelectedItemDesc;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> HealthStatusText;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> ObjectiveText;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UAlphaBuildingMapWidget> BuildingMapWidget;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UVerticalBox> DocumentsListBox;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> DocumentReaderTitle;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> DocumentReaderBody;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> GraphicsStatusText;

private:
	void EnsureDefaultLayout();
	void RebuildAttacheGrid();
	void RebuildDocumentsList();
	void UpdateSelectedItemInspector();
	void SelectGridItem(FName ItemID);
	void SelectGridCellForMove(int32 CellX, int32 CellY);
	void ApplyConsoleCommand(const FString& Command);

	UFUNCTION() void HandleTabAttache()   { SelectTab(0); }
	UFUNCTION() void HandleTabMap()       { SelectTab(1); }
	UFUNCTION() void HandleTabDocs()      { SelectTab(2); }
	UFUNCTION() void HandleTabGraphics()  { SelectTab(3); }
	UFUNCTION() void HandleResumeClicked();

	UFUNCTION() void HandleCtxInspect();
	UFUNCTION() void HandleCtxEquip();
	UFUNCTION() void HandleCtxMove();
	UFUNCTION() void HandleCtxRotate();
	UFUNCTION() void HandleCtxDiscard();

	UFUNCTION() void HandlePresetLow()    { ApplyMobileGraphicsPreset(0); }
	UFUNCTION() void HandlePresetMed()    { ApplyMobileGraphicsPreset(1); }
	UFUNCTION() void HandlePresetHigh()   { ApplyMobileGraphicsPreset(2); }
	UFUNCTION() void HandleToggleFlashlightShadows();
	UFUNCTION() void HandleToggleBloom();
	UFUNCTION() void HandleToggleFilmGrain();
	UFUNCTION() void HandleToggleFps();

	UPROPERTY()
	TWeakObjectPtr<AAlphaPlayerCharacter> OwnerPlayer;

	UPROPERTY()
	TWeakObjectPtr<AAlphaPreviewStage> MateoStage;

	UPROPERTY()
	TArray<TObjectPtr<UButton>> TabButtons;

	FName SelectedItemID = TEXT("flashlight");
	bool bMoveModeActive = false;
	bool bContextMenuOpen = false;
	bool bDraggingMateo = false;
	bool bLayoutBuilt = false;
	FVector2D LastDragPos = FVector2D::ZeroVector;

	// Estado de gráficos móvil
	int32 ActivePreset = 2;
	bool bFlashlightShadowsEnabled = true;
	bool bBloomEnabled = true;
	bool bFilmGrainEnabled = true;
	bool bShowFpsEnabled = true;

	// Estado ECG
	float EcgTime = 0.0f;
	float CurrentBPM = 72.0f;
	bool bOtherworldAlert = false;
};
