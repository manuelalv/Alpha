#pragma once

#include "CoreMinimal.h"
#include "Blueprint/UserWidget.h"
#include "AlphaMainMenuWidget.generated.h"

class AAlphaPlayerCharacter;
class UBorder;
class UButton;
class UCanvasPanel;
class UTextBlock;

DECLARE_DYNAMIC_MULTICAST_DELEGATE(FOnAlphaMainMenuPlay);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FOnAlphaMainMenuFpsChanged, bool, bShowFps);

/**
 * Pantalla de Menú Principal y Ajustes de Alpha (UE5 Android / Desktop):
 * - Se muestra al iniciar la aplicación sobre la vista oscura del Pabellón Alpha (sin texto "Survival Horror").
 * - Botones principales: JUGAR, AJUSTES y SALIR.
 * - Panel completo de AJUSTES: presets gráficos (Bajo / Medio / Alto), sombras de linterna,
 *   Bloom HDR, contador FPS, sensibilidad de cámara táctil y volumen maestro de audio.
 */
UCLASS(Blueprintable)
class ALPHAUE5_API UAlphaMainMenuWidget : public UUserWidget
{
	GENERATED_BODY()

public:
	UFUNCTION(BlueprintCallable, Category = "Alpha|MainMenu")
	void BindToPlayer(AAlphaPlayerCharacter* InPlayer);

	UFUNCTION(BlueprintCallable, Category = "Alpha|MainMenu")
	void SetHasStartedGame(bool bStarted);

	UFUNCTION(BlueprintCallable, Category = "Alpha|MainMenu")
	void OpenSettingsPanel(bool bOpen);

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaMainMenuPlay OnPlayRequested;

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaMainMenuFpsChanged OnFpsVisibilityChanged;

protected:
	virtual void NativeOnInitialized() override;

private:
	void EnsureLayout();
	void RefreshSettingsLabels();
	void ApplyConsoleCommand(const FString& Command);
	void ApplyPreset(int32 PresetIndex);

	UFUNCTION() void HandlePlayClicked();
	UFUNCTION() void HandleSettingsClicked();
	UFUNCTION() void HandleCloseSettingsClicked();
	UFUNCTION() void HandleQuitClicked();

	UFUNCTION() void HandlePresetLow()  { ApplyPreset(0); }
	UFUNCTION() void HandlePresetMed()  { ApplyPreset(1); }
	UFUNCTION() void HandlePresetHigh() { ApplyPreset(2); }
	UFUNCTION() void HandleToggleShadows();
	UFUNCTION() void HandleToggleBloom();
	UFUNCTION() void HandleToggleFps();
	UFUNCTION() void HandleSensDown();
	UFUNCTION() void HandleSensUp();
	UFUNCTION() void HandleVolDown();
	UFUNCTION() void HandleVolUp();

	UPROPERTY()
	TWeakObjectPtr<AAlphaPlayerCharacter> OwnerPlayer;

	UPROPERTY()
	TObjectPtr<UTextBlock> PlayButtonLabel;

	UPROPERTY()
	TObjectPtr<UBorder> SettingsPanel;

	UPROPERTY()
	TObjectPtr<UTextBlock> SettingsSummaryText;

	UPROPERTY()
	TObjectPtr<UTextBlock> SensitivityValueText;

	UPROPERTY()
	TObjectPtr<UTextBlock> VolumeValueText;

	bool bLayoutBuilt = false;
	bool bSettingsVisible = false;
	bool bGameStarted = false;

	int32 ActivePreset = 2;
	bool bShadowsEnabled = true;
	bool bBloomEnabled = true;
	bool bShowFps = true;
	float CameraSensitivity = 0.25f;
	float MasterVolume = 1.0f;
};
