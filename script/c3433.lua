-- WX24-P2-010 ブラック・ウィッシュ
-- このアーツを使用する際、あなたのルリグデッキから黒のアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《黒×3》減る。
-- 対戦相手のシグニを２体まで対象とし、ターン終了時まで、それらは「【常】：あなたの他のシグニ２体を場からトラッシュに置かないかぎりアタックできない。」を得る。
local s,id=GetID()
local function wish(e1,col,sym)
  local art=nil
  local function arts(e,tp) local h=e:GetHandler() return Duel.GetMatchingGroup(function(x) return x~=h and x:IsType(TYPE_ARTS) and x:IsColor(col) end,tp,LOCATION_LDECK,0,nil) end
  e1:SetMinCost(function(e,tp,base) return arts(e,tp):GetCount()>0 and Duel.ReduceCost(base,sym,1) or base end)
  return function(e,tp)
    art=nil
    local base,g=Duel.GetUseCost(),arts(e,tp)
    if g:GetCount()>0 and (not Duel.CanPayEna(tp,base) or Duel.SelectYesNo(tp)) then
      art=Duel.SelectCards(tp,g,1,1):GetFirst()
      Duel.SetUseCost(Duel.ReduceCost(base,sym,1))
    end
  end, function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    if art then Duel.SendToLrigTrash(art,REASON_COST) end
  end
end
local function others(h) return Duel.GetMatchingGroup(function(x) return x~=h and x:IsSigni() end,h:GetControler(),LOCATION_SIGNI,0,nil) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  local declare,cost=wish(e1,COLOR_BLACK,"{B}{B}{B}")
  e1:SetDeclare(declare)
  e1:SetCost(cost)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SIGNI,0,2,nil)
  end)
  e1:SetOperation(function(e)
    for x in Duel.GetTargets():Iter() do
      if x:IsRelateToEffect(e) then
        -- [まで] ターン終了時まで 「【常】：あなたの他のシグニ２体を場からトラッシュに置かないかぎりアタックできない。」:
        -- 다른 시그니가 2체 없으면 어택할 수 없고, 어택하면 선언할 때 2체를 트래시에
        local e1=Effect.CreateEffect(e:GetHandler())
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetDescription(aux.Stringid(id,0))
        e1:SetCode(EFFECT_CANNOT_ATTACK)
        e1:SetCondition(function(e2) return others(e2:GetHandler()):GetCount()<2 end)
        e1:SetReset(RESET_PHASE+PHASE_END)
        x:GrantEffect(e1)
        local e2=Effect.CreateEffect(e:GetHandler())
        e2:SetType(EFFECT_TYPE_SINGLE)
        e2:SetCode(EFFECT_ATTACK_DECLARE)
        e2:SetOperation(function(e3,tp3)
          local h=e3:GetHandler()
          Duel.SendToTrash(Duel.SelectCards(h:GetControler(),others(h),2,2),REASON_COST)
        end)
        e2:SetReset(RESET_PHASE+PHASE_END)
        x:GrantEffect(e2)
      end
    end
  end)
  c:RegisterEffect(e1)
end
