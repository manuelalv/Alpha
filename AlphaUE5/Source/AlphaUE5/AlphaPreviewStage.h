#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "AlphaPreviewStage.generated.h"

class UStaticMeshComponent;
class USceneCaptureComponent2D;
class USpotLightComponent;
class UPointLightComponent;
class UTextureRenderTarget2D;

/**
 * Estudio 3D aislado fuera del mapa (Z = -5000 cm) con iluminación dramática de 3 puntos
 * y SceneCaptureComponent2D -> UTextureRenderTarget2D.
 * Se usa tanto para el visor girable de Mateo Reyes en el inventario (BP_MateoPreviewStage)
 * como para la inspección 360° de objetos estilo Resident Evil.
 */
UCLASS(Blueprintable)
class ALPHAUE5_API AAlphaPreviewStage : public AActor
{
	GENERATED_BODY()

public:
	AAlphaPreviewStage();

	virtual void Tick(float DeltaTime) override;

	UFUNCTION(BlueprintCallable, Category = "Alpha|Preview")
	UTextureRenderTarget2D* EnsureRenderTarget(int32 Width = 512, int32 Height = 768);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Preview")
	void SetupForMateo();

	UFUNCTION(BlueprintCallable, Category = "Alpha|Preview")
	void SetupForInspectMesh(const FString& MeshAssetPath, float UniformScale = 1.0f);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Preview")
	void AddRotationDelta(float DeltaYaw, float DeltaPitch, bool bAllowPitch = false);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Preview")
	void AdjustZoom(float DeltaDistanceCm);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Preview")
	void SetCaptureActive(bool bActive);

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Preview")
	bool IsShowingBackSide() const;

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Preview")
	UTextureRenderTarget2D* GetRenderTarget() const { return RenderTarget; }

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Preview")
	TObjectPtr<USceneComponent> RootPivot;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Preview")
	TObjectPtr<USceneComponent> MeshPivot;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Preview")
	TObjectPtr<UStaticMeshComponent> PreviewMesh;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Preview")
	TObjectPtr<USceneCaptureComponent2D> SceneCapture;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Preview")
	TObjectPtr<USpotLightComponent> KeyLight;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Preview")
	TObjectPtr<UPointLightComponent> RimLight;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Preview")
	TObjectPtr<UPointLightComponent> FillLight;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Preview")
	TObjectPtr<UTextureRenderTarget2D> RenderTarget;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Preview")
	bool bAutoRotateMateo = true;

private:
	bool bCaptureEnabled = false;
	bool bInspectMode = false;
	float CurrentYaw = -18.0f;
	float CurrentPitch = 0.0f;
	float CameraDistanceCm = 320.0f;
	float MinZoomCm = 32.0f;
	float MaxZoomCm = 140.0f;
	float FocusHeightCm = 94.0f;
};
