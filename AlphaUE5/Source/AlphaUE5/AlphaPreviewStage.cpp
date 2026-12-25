#include "AlphaPreviewStage.h"
#include "Components/PointLightComponent.h"
#include "Components/SceneCaptureComponent2D.h"
#include "Components/SpotLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/TextureRenderTarget2D.h"
#include "UObject/ConstructorHelpers.h"

AAlphaPreviewStage::AAlphaPreviewStage()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.bTickEvenWhenPaused = true;

	RootPivot = CreateDefaultSubobject<USceneComponent>(TEXT("RootPivot"));
	SetRootComponent(RootPivot);

	MeshPivot = CreateDefaultSubobject<USceneComponent>(TEXT("MeshPivot"));
	MeshPivot->SetupAttachment(RootPivot);

	PreviewMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("PreviewMesh"));
	PreviewMesh->SetupAttachment(MeshPivot);
	PreviewMesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	PreviewMesh->SetCastShadow(false);

	SceneCapture = CreateDefaultSubobject<USceneCaptureComponent2D>(TEXT("SceneCapture"));
	SceneCapture->SetupAttachment(RootPivot);
	SceneCapture->SetRelativeLocation(FVector(0.0f, -320.0f, 98.0f));
	SceneCapture->SetRelativeRotation(FRotator(-2.0f, 90.0f, 0.0f));
	SceneCapture->FOVAngle = 34.0f;
	SceneCapture->CaptureSource = ESceneCaptureSource::SCS_FinalColorLDR;
	SceneCapture->bCaptureEveryFrame = false;
	SceneCapture->bCaptureOnMovement = false;
	SceneCapture->PrimitiveRenderMode = ESceneCapturePrimitiveRenderMode::PRM_UseShowOnlyList;

	// Iluminación dramática lateral de 3 puntos estilo menú RE4 Remake (calibrada para Mobile HDR)
	KeyLight = CreateDefaultSubobject<USpotLightComponent>(TEXT("KeyLight"));
	KeyLight->SetupAttachment(RootPivot);
	KeyLight->SetRelativeLocation(FVector(150.0f, -210.0f, 230.0f));
	KeyLight->SetRelativeRotation(FRotator(-34.0f, 125.0f, 0.0f));
	KeyLight->SetIntensityUnits(ELightUnits::Lumens);
	KeyLight->SetIntensity(320.0f);
	KeyLight->SetAttenuationRadius(700.0f);
	KeyLight->SetOuterConeAngle(48.0f);
	KeyLight->SetLightColor(FLinearColor(1.0f, 0.92f, 0.80f));
	KeyLight->SetCastShadows(false);

	RimLight = CreateDefaultSubobject<UPointLightComponent>(TEXT("RimLight"));
	RimLight->SetupAttachment(RootPivot);
	RimLight->SetRelativeLocation(FVector(-160.0f, 150.0f, 175.0f));
	RimLight->SetIntensityUnits(ELightUnits::Lumens);
	RimLight->SetIntensity(150.0f);
	RimLight->SetAttenuationRadius(600.0f);
	RimLight->SetLightColor(FLinearColor(0.45f, 0.76f, 0.72f));
	RimLight->SetCastShadows(false);

	FillLight = CreateDefaultSubobject<UPointLightComponent>(TEXT("FillLight"));
	FillLight->SetupAttachment(RootPivot);
	FillLight->SetRelativeLocation(FVector(-130.0f, -150.0f, 90.0f));
	FillLight->SetIntensityUnits(ELightUnits::Lumens);
	FillLight->SetIntensity(65.0f);
	FillLight->SetAttenuationRadius(500.0f);
	FillLight->SetLightColor(FLinearColor(0.76f, 0.58f, 0.44f));
	FillLight->SetCastShadows(false);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> MateoMesh(TEXT("/Game/Characters/Mateo/SM_MateoReyes"));
	if (MateoMesh.Succeeded())
	{
		PreviewMesh->SetStaticMesh(MateoMesh.Object);
	}

	static ConstructorHelpers::FObjectFinder<UTextureRenderTarget2D> MateoRT(TEXT("/Game/UI/RT_MateoPreview"));
	if (MateoRT.Succeeded())
	{
		RenderTarget = MateoRT.Object;
		SceneCapture->TextureTarget = RenderTarget;
	}
}

UTextureRenderTarget2D* AAlphaPreviewStage::EnsureRenderTarget(int32 Width, int32 Height)
{
	if (!RenderTarget)
	{
		RenderTarget = NewObject<UTextureRenderTarget2D>(this, TEXT("AlphaDynamicPreviewRT"));
		RenderTarget->RenderTargetFormat = ETextureRenderTargetFormat::RTF_RGBA8;
		RenderTarget->ClearColor = FLinearColor(0.015f, 0.020f, 0.020f, 0.0f);
		RenderTarget->InitAutoFormat(Width, Height);
		RenderTarget->UpdateResourceImmediate(true);
	}
	if (SceneCapture)
	{
		SceneCapture->TextureTarget = RenderTarget;
		SceneCapture->ShowOnlyActors.Empty();
		SceneCapture->ShowOnlyActors.Add(this);
	}
	return RenderTarget;
}

void AAlphaPreviewStage::SetupForMateo()
{
	bInspectMode = false;
	bAutoRotateMateo = true;
	CurrentYaw = -18.0f;
	CurrentPitch = 0.0f;
	CameraDistanceCm = 330.0f;
	FocusHeightCm = 94.0f;

	if (UStaticMesh* Mateo = LoadObject<UStaticMesh>(nullptr, TEXT("/Game/Characters/Mateo/SM_MateoReyes")))
	{
		PreviewMesh->SetStaticMesh(Mateo);
	}
	PreviewMesh->SetRelativeScale3D(FVector(1.0f));
	MeshPivot->SetRelativeLocation(FVector::ZeroVector);
	MeshPivot->SetRelativeRotation(FRotator(0.0f, CurrentYaw, 0.0f));

	SceneCapture->FOVAngle = 34.0f;
	SceneCapture->SetRelativeLocation(FVector(0.0f, -CameraDistanceCm, FocusHeightCm + 6.0f));
	SceneCapture->SetRelativeRotation(FRotator(-1.5f, 90.0f, 0.0f));
	EnsureRenderTarget(512, 768);
}

void AAlphaPreviewStage::SetupForInspectMesh(const FString& MeshAssetPath, float UniformScale)
{
	bInspectMode = true;
	bAutoRotateMateo = false;
	CurrentYaw = 0.0f;
	CurrentPitch = -12.0f;
	CameraDistanceCm = 74.0f;
	MinZoomCm = 34.0f;
	MaxZoomCm = 135.0f;
	FocusHeightCm = 0.0f;

	if (!MeshAssetPath.IsEmpty())
	{
		if (UStaticMesh* LoadedMesh = LoadObject<UStaticMesh>(nullptr, *MeshAssetPath))
		{
			PreviewMesh->SetStaticMesh(LoadedMesh);
		}
	}
	PreviewMesh->SetRelativeScale3D(FVector(UniformScale));
	MeshPivot->SetRelativeLocation(FVector::ZeroVector);
	MeshPivot->SetRelativeRotation(FRotator(CurrentPitch, CurrentYaw, 0.0f));

	SceneCapture->FOVAngle = 38.0f;
	SceneCapture->SetRelativeLocation(FVector(0.0f, -CameraDistanceCm, 4.0f));
	SceneCapture->SetRelativeRotation(FRotator(-2.5f, 90.0f, 0.0f));
	EnsureRenderTarget(640, 640);
}

void AAlphaPreviewStage::AddRotationDelta(float DeltaYaw, float DeltaPitch, bool bAllowPitch)
{
	bAutoRotateMateo = false;
	CurrentYaw = FRotator::NormalizeAxis(CurrentYaw + DeltaYaw);
	if (bAllowPitch)
	{
		CurrentPitch = FMath::Clamp(CurrentPitch + DeltaPitch, -78.0f, 78.0f);
	}
	if (MeshPivot)
	{
		MeshPivot->SetRelativeRotation(FRotator(CurrentPitch, CurrentYaw, 0.0f));
	}
	if (bCaptureEnabled && SceneCapture)
	{
		SceneCapture->CaptureScene();
	}
}

void AAlphaPreviewStage::AdjustZoom(float DeltaDistanceCm)
{
	if (!bInspectMode || !SceneCapture)
	{
		return;
	}
	CameraDistanceCm = FMath::Clamp(CameraDistanceCm + DeltaDistanceCm, MinZoomCm, MaxZoomCm);
	SceneCapture->SetRelativeLocation(FVector(0.0f, -CameraDistanceCm, 4.0f));
	if (bCaptureEnabled)
	{
		SceneCapture->CaptureScene();
	}
}

void AAlphaPreviewStage::SetCaptureActive(bool bActive)
{
	bCaptureEnabled = bActive;
	if (SceneCapture)
	{
		SceneCapture->bCaptureEveryFrame = bActive;
		if (bActive)
		{
			EnsureRenderTarget(bInspectMode ? 640 : 512, bInspectMode ? 640 : 768);
			SceneCapture->CaptureScene();
		}
	}
}

bool AAlphaPreviewStage::IsShowingBackSide() const
{
	return FMath::Abs(FRotator::NormalizeAxis(CurrentYaw)) >= 135.0f;
}

void AAlphaPreviewStage::Tick(float DeltaTime)
{
	Super::Tick(DeltaTime);

	if (!bCaptureEnabled || bInspectMode || !bAutoRotateMateo || !MeshPivot)
	{
		return;
	}

	CurrentYaw = FRotator::NormalizeAxis(CurrentYaw + DeltaTime * 14.0f);
	const float BobZ = FMath::Sin(GetWorld()->GetRealTimeSeconds() * 2.1f) * 0.8f;
	MeshPivot->SetRelativeLocation(FVector(0.0f, 0.0f, BobZ));
	MeshPivot->SetRelativeRotation(FRotator(0.0f, CurrentYaw, 0.0f));
}
