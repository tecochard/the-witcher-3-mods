@addField(CR4HudModuleItemInfo)
private var fourPotionsMode : bool;

@addField(CR4HudModuleItemInfo)
private var fourPotionsFlashMode : CScriptedFlashFunction;

@wrapMethod(CR4HudModuleItemInfo)
function OnConfigUI()
{
    var moduleFlash : CScriptedFlashSprite;
    var configured : bool;

    configured = wrappedMethod();
    moduleFlash = GetModuleFlash();
    fourPotionsFlashMode = moduleFlash.GetMemberFlashFunction("setFourPotionsMode");
    fourPotionsMode = false;
    return configured;
}

@wrapMethod(CR4HudModuleItemInfo)
function GetKeyByBinding(bindingName : HudItemInfoBinding) : int
{
    if (fourPotionsMode)
    {
        switch (bindingName)
        {
            case HudItemInfoBinding_potion1: return (int)IK_Pad_DigitUp;
            case HudItemInfoBinding_potion2: return (int)IK_Pad_DigitLeft;
            case HudItemInfoBinding_potion3: return (int)IK_Pad_DigitRight;
            case HudItemInfoBinding_potion4: return (int)IK_Pad_DigitDown;
        }
    }

    return wrappedMethod(bindingName);
}

@replaceMethod(CR4HudModuleItemInfo)
function OnTick( timeDelta : float )
{
    var item0, item1, item2 : SItemUniqueId;
    var alterItem1, alterItem2 : SItemUniqueId;
    var switchAnimation : int;
    var playerInv : CInventoryComponent;
    var witcherPlayer : W3PlayerWitcher;

    var runword6Applied : bool;
    var forcedIconUpdate : bool;
    var showFourPotions : bool;

    var steelOils, silverOils : array<SItemUniqueId>;
    var steelOil, silverOil : SItemUniqueId;
    var steelOilItemNames, silverOilItemNames : array<W3Effect_Oil>;
    var i : int;


    if ( !CanTick( timeDelta ) )
    {
        return true;
    }

    witcherPlayer = GetWitcherPlayer();

    if( m_IsPlayerCiri != thePlayer.IsCiri() )
    {
        m_IsPlayerCiri = thePlayer.IsCiri();
        ClearItems();
        m_fPlayerSwitchForceHideTime = 1.f;
    }

    showFourPotions = !m_IsPlayerCiri && !radialMenuOn && FourPotionsOnFoot();
    forcedIconUpdate = fourPotionsMode != showFourPotions;
    if (forcedIconUpdate)
    {
        fourPotionsMode = showFourPotions;
        fourPotionsFlashMode.InvokeSelfOneArg(FlashArgBool(fourPotionsMode));
    }

    if (m_fPlayerSwitchForceHideTime > 0.f)
    {
        m_fxHideSlotsSFF.InvokeSelfOneArg(FlashArgBool(!m_IsPlayerCiri));
        m_fPlayerSwitchForceHideTime -= timeDelta;
    }

    if( m_IsPlayerCiri )
    {
        item0 = GetCiriItem();
        UpdateItem( item0, m_currentItemSelected, m_currentItemSelectedAmmo, HudItemInfoBinding_item1, 0 );
    }
    else
    {
        item0 = witcherPlayer.GetSelectedItemId();

        if ( theInput.LastUsedGamepad() && !fourPotionsMode )
        {
            witcherPlayer.GetItemEquippedOnSlot( witcherPlayer.GetSelectedPotionSlotUpper(), item1 );
            witcherPlayer.GetItemEquippedOnSlot( witcherPlayer.GetSelectedPotionSlotLower(), item2 );

            if ( witcherPlayer.GetSelectedPotionSlotUpper() == EES_Potion1)
            {
                witcherPlayer.GetItemEquippedOnSlot( EES_Potion3, alterItem1 );
            }
            else
            {
                witcherPlayer.GetItemEquippedOnSlot( EES_Potion1, alterItem1 );
            }

            if ( witcherPlayer.GetSelectedPotionSlotLower() == EES_Potion2)
            {
                witcherPlayer.GetItemEquippedOnSlot( EES_Potion4, alterItem2 );
            }
            else
            {
                witcherPlayer.GetItemEquippedOnSlot( EES_Potion2, alterItem2 );
            }

            playerInv = thePlayer.GetInventory();

            if ( !playerInv.IsIdValid(item1) && playerInv.IsIdValid( alterItem1 ) )
            {
                witcherPlayer.FlipSelectedPotion( true );
            }
            else if ( !playerInv.IsIdValid(item2) && playerInv.IsIdValid( alterItem2 ) )
            {
                witcherPlayer.FlipSelectedPotion( false );
            }
            else if ( m_currentItemOnSlot1 == alterItem1 )
            {
                switchAnimation = 1;
            }
            else if ( m_currentItemOnSlot2 == alterItem2 )
            {
                switchAnimation = 2;
            }
            else
            {
                switchAnimation = -1;
            }
        }
        else
        {
            switchAnimation = -1;
            witcherPlayer.GetItemEquippedOnSlot( EES_Potion1, item1 );
            witcherPlayer.GetItemEquippedOnSlot( EES_Potion2, item2 );
            witcherPlayer.GetItemEquippedOnSlot( EES_Potion3, alterItem1 );
            witcherPlayer.GetItemEquippedOnSlot( EES_Potion4, alterItem2 );
        }

        runword6Applied = witcherPlayer.HasRunewordActive('Runeword 6 _Stats');

        if (m_runword6Applied != runword6Applied)
        {
            m_runword6Applied = runword6Applied;
            forcedIconUpdate = true;
        }
        UpdateItem( item0,      m_currentItemSelected, m_currentItemSelectedAmmo, HudItemInfoBinding_item1,   0, forcedIconUpdate );
        UpdateItem( item1,      m_currentItemOnSlot1,  m_currentItemOnSlot1Ammo,  HudItemInfoBinding_potion1, 1, forcedIconUpdate );
        UpdateItem( item2,      m_currentItemOnSlot2,  m_currentItemOnSlot2Ammo,  HudItemInfoBinding_potion2, 2, forcedIconUpdate );
        UpdateItem( alterItem1, m_currentItemOnSlot3,  m_currentItemOnSlot3Ammo,  HudItemInfoBinding_potion3, 3, forcedIconUpdate );
        UpdateItem( alterItem2, m_currentItemOnSlot4,  m_currentItemOnSlot4Ammo,  HudItemInfoBinding_potion4, 4, forcedIconUpdate );


        if(radialMenuOn && !m_IsPlayerCiri)
        {
            steelOilItemNames = thePlayer.inv.GetOilsAppliedOnItem( thePlayer.GetEquippedSword( true ) );
            silverOilItemNames = thePlayer.inv.GetOilsAppliedOnItem( thePlayer.GetEquippedSword( false ) );
            for(i=0;i<steelOilItemNames.Size();i+=1)
            {
                if( thePlayer.inv.HasItem( steelOilItemNames[i].GetOilItemName() ) )
                {
                    steelOils = thePlayer.inv.GetItemsByName(steelOilItemNames[i].GetOilItemName());
                    break;
                }
            }
            for(i=0;i<silverOilItemNames.Size();i+=1)
            {
                if( thePlayer.inv.HasItem( silverOilItemNames[i].GetOilItemName() ) )
                {
                    silverOils = thePlayer.inv.GetItemsByName(silverOilItemNames[i].GetOilItemName());
                    break;
                }
            }
            steelOil = steelOils[0];
            silverOil = silverOils[0];
            UpdateItem( steelOil, m_currentItemOnSlotSteelSword,  m_currentItemOnSlotSteelSwordAmmo,  HudItemInfoBinding_steelsword, 5, forcedIconUpdate );
            UpdateItem( silverOil, m_currentItemOnSlotSilverSword,  m_currentItemOnSlotSilverSwordAmmo,  HudItemInfoBinding_silversword, 6, forcedIconUpdate );
        }


        if ( switchAnimation != -1 )
        {
            m_fxSwitchAnimation.InvokeSelfOneArg( FlashArgInt( switchAnimation ) );
        }
    }


    SetAlwaysDisplayed(thePlayer.IsCombatMusicEnabled() || thePlayer.GetHealthPercents() < 1.f
        || (fourPotionsMode && thePlayer.IsInCombat()));
    return true;
}
