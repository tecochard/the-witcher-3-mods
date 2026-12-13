function FourPotionsOnFoot() : bool
{
    var context : name;
    context = theInput.GetContext();
    return context == 'Exploration' || context == 'Combat';
}

@wrapMethod(CPlayerInput)
function Initialize(isFromLoad : bool, optional previousInput : CPlayerInput)
{
    wrappedMethod(isFromLoad, previousInput);
    theInput.RegisterListener(this, 'OnFourPotionsDrink', 'FourPotionsUp');
    theInput.RegisterListener(this, 'OnFourPotionsDrink', 'FourPotionsDown');
    theInput.RegisterListener(this, 'OnFourPotionsDrink', 'FourPotionsLeft');
    theInput.RegisterListener(this, 'OnFourPotionsDrink', 'FourPotionsRight');
    theInput.RegisterListener(this, 'OnFourPotionsSword', 'FourPotionsSteel');
    theInput.RegisterListener(this, 'OnFourPotionsSword', 'FourPotionsSilver');
}

@addMethod(CPlayerInput)
event OnFourPotionsDrink(action : SInputAction)
{
    var slot : EEquipmentSlots;

    if (!thePlayer || thePlayer.IsCiri() || !FourPotionsOnFoot() || CheckRadialMenu())
        return false;

    if (GetIsAltSignCastingPressed() && theInput.GetMouserControllerScheme() == MouserControllerScheme_Dynamic)
    {
        switch (action.aName)
        {
            case 'FourPotionsUp':    return OnCommDrinkPotion1(action);
            case 'FourPotionsDown':  return OnCommDrinkPotion2(action);
            case 'FourPotionsLeft':  return OnCommSteelSword(action);
            case 'FourPotionsRight': return OnCommSilverSword(action);
        }
    }

    if (!IsReleased(action) || theInput.GetLastActivationTime(action.aName) >= 0.3f)
        return false;

    switch (action.aName)
    {
        case 'FourPotionsUp':    slot = EES_Potion1; break;
        case 'FourPotionsLeft':  slot = EES_Potion2; break;
        case 'FourPotionsRight': slot = EES_Potion3; break;
        case 'FourPotionsDown':  slot = EES_Potion4; break;
        default: return false;
    }

    if ((action.aName == 'FourPotionsLeft' || action.aName == 'FourPotionsRight') && theInput.IsActionPressed('Alternate'))
        return false;

    if (!IsActionAllowed(EIAB_QuickSlots))
    {
        thePlayer.DisplayActionDisallowedHudMessage(EIAB_QuickSlots);
        return false;
    }

    GetWitcherPlayer().OnPotionDrinkKeyboardsInput(slot);
    return true;
}

@addMethod(CPlayerInput)
event OnFourPotionsSword(action : SInputAction)
{
    var isSteel : bool;

    if (!IsPressed(action) || !thePlayer || thePlayer.IsCiri() || !FourPotionsOnFoot() || CheckRadialMenu())
        return false;

    if (theInput.IsActionPressed('Alternate') || !thePlayer.GetBIsInputAllowed() || !thePlayer.GetWeaponHolster().IsMeleeWeaponReady())
        return false;

    isSteel = action.aName == 'FourPotionsSteel';
    if ((isSteel && thePlayer.IsWeaponHeld('steelsword')) || (!isSteel && thePlayer.IsWeaponHeld('silversword')))
    {
        thePlayer.PushCombatActionOnBuffer(EBAT_Sheathe_Sword, BS_Pressed);
    }
    else if (!IsActionAllowed(EIAB_DrawWeapon))
    {
        return false;
    }
    else if (isSteel)
    {
        thePlayer.PushCombatActionOnBuffer(EBAT_Draw_Steel, BS_Pressed);
    }
    else
    {
        thePlayer.PushCombatActionOnBuffer(EBAT_Draw_Silver, BS_Pressed);
    }

    if (thePlayer.GetBIsCombatActionAllowed())
        thePlayer.ProcessCombatActionBuffer();
    return true;
}
