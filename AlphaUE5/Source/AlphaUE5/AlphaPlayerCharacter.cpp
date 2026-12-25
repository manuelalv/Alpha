#include "AlphaPlayerCharacter.h"
#include "AlphaHUD.h"
#include "AlphaInventoryComponent.h"
#include "InteractableInterface.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/InputComponent.h"
#include "Components/SpotLightComponent.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "Sound/SoundBase.h"
#include "UObject/ConstructorHelpers.h"

AAlphaPlayerCharacter::AAlphaPlayerCharacter()
{
	PrimaryActorTick.bCanEverTick = true;

	GetCapsuleComponent()->InitCapsuleSize(34.0f, 88.0f);

	if (UCharacterMovementComponent* MoveComp = GetCharacterMovement())
	{
		MoveComp->MaxWalkSpeed = WalkSpeed;
		MoveComp->BrakingDecelerationWalking = 1600.0f;
		MoveComp->MaxAcceleration = 1400.0f;
		MoveComp->bOrientRotationToMovement = false;
	}

	bUseControllerRotationYaw = true;
	bUseControllerRotationPitch = false;
	bUseControllerRotationRoll = false;

	// Cámara primera persona a altura ocular (~1.62 m sobre el suelo con cápsula de 88 cm)
	FirstPersonCamera = CreateDefaultSubobject<UCameraComponent>(TEXT("FirstPersonCamera"));
	FirstPersonCamera->SetupAttachment(GetCapsuleComponent());
	FirstPersonCamera->SetRelativeLocation(FVector(0.0f, 0.0f, 64.0f));
	FirstPersonCamera->bUsePawnControlRotation = true;
	FirstPersonCamera->FieldOfView = 72.0f;

	// Linterna táctica: Cono interno focalizado (con sombras dinámicas móviles, calibrada para Mobile HDR)
	InnerFlashlightCone = CreateDefaultSubobject<USpotLightComponent>(TEXT("InnerFlashlightCone"));
	InnerFlashlightCone->SetupAttachment(FirstPersonCamera);
	InnerFlashlightCone->SetRelativeLocation(FVector(14.0f, 10.0f, -10.0f));
	InnerFlashlightCone->SetIntensityUnits(ELightUnits::Lumens);
	InnerFlashlightCone->SetIntensity(750.0f);
	InnerFlashlightCone->SetAttenuationRadius(1400.0f);
	InnerFlashlightCone->SetInnerConeAngle(12.0f);
	InnerFlashlightCone->SetOuterConeAngle(24.0f);
	InnerFlashlightCone->SetLightColor(FLinearColor(0.98f, 0.94f, 0.84f));
	InnerFlashlightCone->SetCastShadows(true);
	InnerFlashlightCone->SetMobility(EComponentMobility::Movable);

	// Linterna táctica: Cono externo amplio suave (sin sombras para mantener 60 FPS móvil)
	OuterFlashlightCone = CreateDefaultSubobject<USpotLightComponent>(TEXT("OuterFlashlightCone"));
	OuterFlashlightCone->SetupAttachment(FirstPersonCamera);
	OuterFlashlightCone->SetRelativeLocation(FVector(14.0f, 10.0f, -10.0f));
	OuterFlashlightCone->SetIntensityUnits(ELightUnits::Lumens);
	OuterFlashlightCone->SetIntensity(160.0f);
	OuterFlashlightCone->SetAttenuationRadius(850.0f);
	OuterFlashlightCone->SetInnerConeAngle(28.0f);
	OuterFlashlightCone->SetOuterConeAngle(52.0f);
	OuterFlashlightCone->SetLightColor(FLinearColor(0.84f, 0.90f, 0.84f));
	OuterFlashlightCone->SetCastShadows(false);
	OuterFlashlightCone->SetMobility(EComponentMobility::Movable);

	InventoryComponent = CreateDefaultSubobject<UAlphaInventoryComponent>(TEXT("InventoryComponent"));

	static ConstructorHelpers::FObjectFinder<USoundBase> ClickSfx(TEXT("/Game/Audio/Mixkit/SFX_flashlight_click"));
	if (ClickSfx.Succeeded())
	{
		FlashlightClickSound = ClickSfx.Object;
	}
}

void AAlphaPlayerCharacter::BeginPlay()
{
	Super::BeginPlay();

	if (APlayerController* PC = Cast<APlayerController>(GetController()))
	{
		if (UEnhancedInputLocalPlayerSubsystem* Subsystem = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(PC->GetLocalPlayer()))
		{
			if (DefaultMappingContext)
			{
				Subsystem->AddMappingContext(DefaultMappingContext, 0);
			}
		}
	}

	ApplyFlashlightVisibility();
}

void AAlphaPlayerCharacter::Tick(float DeltaTime)
{
	Super::Tick(DeltaTime);

	if (!bInventoryOpen)
	{
		UpdateInteractionTrace();
	}
}

void AAlphaPlayerCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
	Super::SetupPlayerInputComponent(PlayerInputComponent);

	// Ejes directos para Virtual Joysticks de Android y teclado/ratón (funcionan sin IMC externo)
	PlayerInputComponent->BindAxis(TEXT("MoveForward"), this, &AAlphaPlayerCharacter::MoveForwardAxis);
	PlayerInputComponent->BindAxis(TEXT("MoveRight"), this, &AAlphaPlayerCharacter::MoveRightAxis);
	PlayerInputComponent->BindAxis(TEXT("Turn"), this, &AAlphaPlayerCharacter::TurnAxis);
	PlayerInputComponent->BindAxis(TEXT("LookUp"), this, &AAlphaPlayerCharacter::LookUpAxis);

	PlayerInputComponent->BindAction(TEXT("Interact"), IE_Pressed, this, &AAlphaPlayerCharacter::TryInteract);
	PlayerInputComponent->BindAction(TEXT("ToggleFlashlight"), IE_Pressed, this, &AAlphaPlayerCharacter::ToggleFlashlight);
	PlayerInputComponent->BindAction(TEXT("OpenInventory"), IE_Pressed, this, &AAlphaPlayerCharacter::ToggleInventory);

	// Arrastre táctil libre en la mitad derecha de la pantalla para girar la cámara en Android
	PlayerInputComponent->BindTouch(IE_Pressed, this, &AAlphaPlayerCharacter::OnTouchPressed);
	PlayerInputComponent->BindTouch(IE_Repeat, this, &AAlphaPlayerCharacter::OnTouchMoved);
	PlayerInputComponent->BindTouch(IE_Released, this, &AAlphaPlayerCharacter::OnTouchReleased);

	if (UEnhancedInputComponent* EIC = Cast<UEnhancedInputComponent>(PlayerInputComponent))
	{
		if (MoveAction)
		{
			EIC->BindAction(MoveAction, ETriggerEvent::Triggered, this, &AAlphaPlayerCharacter::OnMove);
		}
		if (LookAction)
		{
			EIC->BindAction(LookAction, ETriggerEvent::Triggered, this, &AAlphaPlayerCharacter::OnLook);
		}
		if (SprintAction)
		{
			EIC->BindAction(SprintAction, ETriggerEvent::Started, this, &AAlphaPlayerCharacter::OnSprintStarted);
			EIC->BindAction(SprintAction, ETriggerEvent::Completed, this, &AAlphaPlayerCharacter::OnSprintCompleted);
		}
		if (InteractAction)
		{
			EIC->BindAction(InteractAction, ETriggerEvent::Started, this, &AAlphaPlayerCharacter::TryInteract);
		}
		if (FlashlightAction)
		{
			EIC->BindAction(FlashlightAction, ETriggerEvent::Started, this, &AAlphaPlayerCharacter::ToggleFlashlight);
		}
		if (InventoryAction)
		{
			EIC->BindAction(InventoryAction, ETriggerEvent::Started, this, &AAlphaPlayerCharacter::ToggleInventory);
		}
	}
}

void AAlphaPlayerCharacter::MoveForwardAxis(float AxisValue)
{
	if (!bInventoryOpen && Controller != nullptr && !FMath::IsNearlyZero(AxisValue))
	{
		AddMovementInput(GetActorForwardVector(), AxisValue);
	}
}

void AAlphaPlayerCharacter::MoveRightAxis(float AxisValue)
{
	if (!bInventoryOpen && Controller != nullptr && !FMath::IsNearlyZero(AxisValue))
	{
		AddMovementInput(GetActorRightVector(), AxisValue);
	}
}

void AAlphaPlayerCharacter::TurnAxis(float AxisValue)
{
	if (!bInventoryOpen && Controller != nullptr && !FMath::IsNearlyZero(AxisValue))
	{
		AddControllerYawInput(AxisValue * TouchLookSensitivity * 6.0f);
	}
}

void AAlphaPlayerCharacter::LookUpAxis(float AxisValue)
{
	if (!bInventoryOpen && Controller != nullptr && !FMath::IsNearlyZero(AxisValue))
	{
		AddControllerPitchInput(AxisValue * TouchLookSensitivity * 5.0f);
	}
}

void AAlphaPlayerCharacter::OnTouchPressed(ETouchIndex::Type FingerIndex, FVector Location)
{
	if (bInventoryOpen)
	{
		return;
	}
	int32 ViewW = 1920, ViewH = 1080;
	if (APlayerController* PC = Cast<APlayerController>(GetController()))
	{
		PC->GetViewportSize(ViewW, ViewH);
	}
	// Mitad derecha de la pantalla dedicada a girar la cámara libremente
	if (Location.X >= ViewW * 0.42f && !bTouchLooking)
	{
		bTouchLooking = true;
		LookFingerIndex = FingerIndex;
		LastTouchLookPos = FVector2D(Location.X, Location.Y);
	}
}

void AAlphaPlayerCharacter::OnTouchMoved(ETouchIndex::Type FingerIndex, FVector Location)
{
	if (bTouchLooking && FingerIndex == LookFingerIndex && !bInventoryOpen)
	{
		const FVector2D Cur(Location.X, Location.Y);
		const FVector2D Delta = Cur - LastTouchLookPos;
		LastTouchLookPos = Cur;
		HandleTouchLook(Delta);
	}
}

void AAlphaPlayerCharacter::OnTouchReleased(ETouchIndex::Type FingerIndex, FVector Location)
{
	if (bTouchLooking && FingerIndex == LookFingerIndex)
	{
		bTouchLooking = false;
	}
}

void AAlphaPlayerCharacter::OnMove(const FInputActionValue& Value)
{
	if (bInventoryOpen)
	{
		return;
	}

	const FVector2D MovementVector = Value.Get<FVector2D>();
	if (Controller != nullptr)
	{
		AddMovementInput(GetActorForwardVector(), MovementVector.Y);
		AddMovementInput(GetActorRightVector(), MovementVector.X);
	}
}

void AAlphaPlayerCharacter::OnLook(const FInputActionValue& Value)
{
	if (bInventoryOpen)
	{
		return;
	}

	const FVector2D LookAxis = Value.Get<FVector2D>();
	if (Controller != nullptr)
	{
		AddControllerYawInput(LookAxis.X);
		AddControllerPitchInput(LookAxis.Y);
	}
}

void AAlphaPlayerCharacter::HandleTouchLook(FVector2D Delta)
{
	if (bInventoryOpen || Controller == nullptr)
	{
		return;
	}
	AddControllerYawInput(Delta.X * TouchLookSensitivity);
	AddControllerPitchInput(-Delta.Y * TouchLookSensitivity);
}

void AAlphaPlayerCharacter::OnSprintStarted(const FInputActionValue& Value)
{
	if (UCharacterMovementComponent* MoveComp = GetCharacterMovement())
	{
		MoveComp->MaxWalkSpeed = SprintSpeed;
	}
}

void AAlphaPlayerCharacter::OnSprintCompleted(const FInputActionValue& Value)
{
	if (UCharacterMovementComponent* MoveComp = GetCharacterMovement())
	{
		MoveComp->MaxWalkSpeed = WalkSpeed;
	}
}

void AAlphaPlayerCharacter::ToggleFlashlight()
{
	bIsFlashlightOn = !bIsFlashlightOn;
	ApplyFlashlightVisibility();

	if (FlashlightClickSound)
	{
		UGameplayStatics::PlaySoundAtLocation(this, FlashlightClickSound, GetActorLocation());
	}

	OnFlashlightToggled.Broadcast(bIsFlashlightOn);
}

void AAlphaPlayerCharacter::ApplyFlashlightVisibility()
{
	if (InnerFlashlightCone)
	{
		InnerFlashlightCone->SetVisibility(bIsFlashlightOn);
	}
	if (OuterFlashlightCone)
	{
		OuterFlashlightCone->SetVisibility(bIsFlashlightOn);
	}
}

void AAlphaPlayerCharacter::UpdateInteractionTrace()
{
	if (!FirstPersonCamera || !GetWorld())
	{
		return;
	}

	const FVector Start = FirstPersonCamera->GetComponentLocation();
	const FVector End = Start + (FirstPersonCamera->GetForwardVector() * InteractionRange);

	FHitResult Hit;
	FCollisionQueryParams Params(SCENE_QUERY_STAT(AlphaInteractTrace), false, this);

	AActor* HitInteractable = nullptr;
	FText NewPrompt = FText::GetEmpty();

	if (GetWorld()->LineTraceSingleByChannel(Hit, Start, End, ECC_Visibility, Params))
	{
		AActor* HitActor = Hit.GetActor();
		if (HitActor && HitActor->GetClass()->ImplementsInterface(UInteractableInterface::StaticClass()))
		{
			HitInteractable = HitActor;
			NewPrompt = IInteractableInterface::Execute_GetInteractionPrompt(HitActor);
		}
	}

	CurrentInteractable = HitInteractable;
	if (!NewPrompt.EqualTo(CurrentInteractionPrompt))
	{
		CurrentInteractionPrompt = NewPrompt;
		OnInteractionPromptChanged.Broadcast(CurrentInteractionPrompt);
	}
}

void AAlphaPlayerCharacter::TryInteract()
{
	if (bInventoryOpen || !CurrentInteractable)
	{
		return;
	}

	if (CurrentInteractable->GetClass()->ImplementsInterface(UInteractableInterface::StaticClass()))
	{
		IInteractableInterface::Execute_OnInteract(CurrentInteractable, this);
		// Refrescar prompt inmediatamente tras interactuar (p. ej. Abrir -> Cerrar)
		UpdateInteractionTrace();
	}
}

void AAlphaPlayerCharacter::ToggleInventory()
{
	if (APlayerController* PC = Cast<APlayerController>(GetController()))
	{
		if (AAlphaHUD* AlphaHud = Cast<AAlphaHUD>(PC->GetHUD()))
		{
			AlphaHud->ToggleInventoryMenu();
			bInventoryOpen = AlphaHud->IsInventoryOpen();
			OnInventoryToggled.Broadcast(bInventoryOpen);
			return;
		}
		bInventoryOpen = !bInventoryOpen;
		PC->SetShowMouseCursor(bInventoryOpen);
		PC->SetIgnoreLookInput(bInventoryOpen);
		PC->SetIgnoreMoveInput(bInventoryOpen);
	}
	OnInventoryToggled.Broadcast(bInventoryOpen);
}

void AAlphaPlayerCharacter::SetSprinting(bool bSprinting)
{
	if (UCharacterMovementComponent* MoveComp = GetCharacterMovement())
	{
		MoveComp->MaxWalkSpeed = bSprinting ? SprintSpeed : WalkSpeed;
	}
}

void AAlphaPlayerCharacter::SetFlashlightShadowsEnabled(bool bEnabled)
{
	if (InnerFlashlightCone)
	{
		InnerFlashlightCone->SetCastShadows(bEnabled);
	}
}

float AAlphaPlayerCharacter::ComputeRadioAnomalyStrength() const
{
	// Ecos del pasado en el Pabellón Alpha (en cm UE5, g2u de los puntos de anomalía)
	static const FVector AnomalyPoints[] = {
		FVector(95.0f, 540.0f, 100.0f),    // Silla de ruedas en el pasillo
		FVector(-750.0f, 1040.0f, 100.0f), // Habitación 407 (Clara)
		FVector(760.0f, 1080.0f, 110.0f)   // Radio en Ala de Aislamiento (Otherworld)
	};

	const FVector MyLoc = GetActorLocation();
	float MaxStrength = 0.0f;
	for (const FVector& Pt : AnomalyPoints)
	{
		const float Dist = FVector::Dist(MyLoc, Pt);
		const float Strength = FMath::Clamp(1.0f - (Dist / 650.0f), 0.0f, 1.0f);
		MaxStrength = FMath::Max(MaxStrength, Strength);
	}
	return MaxStrength;
}

void AAlphaPlayerCharacter::NotifyHudMessage(const FText& Message, float Duration)
{
	OnHudMessage.Broadcast(Message, Duration);
}
