-- WX24-P2-008 加持祈禱
-- このアーツを使用する際、あなたのルリグデッキから緑のアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、このアーツの使用コストは《緑×3》減る。
-- このターン、次とその次にあなたがダメージを受ける場合、代わりにダメージを受けない。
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
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  local declare,cost=wish(e1,COLOR_GREEN,"{G}{G}{G}")
  e1:SetDeclare(declare)
  e1:SetCost(cost)
  -- [の間] 「このターン、次とその次」: 한 번씩 쓰이는 두 개. 【ランサー】 크러시는 데미지가 아니다(FAQ 2)
  -- 【ルリグバリア】와 겹치면 코어는 이쪽을 먼저 쓴다(FAQ 1은 고를 수 있다. 턴 끝에 사라지는 이쪽을 먼저 쓰는 편이 늘 낫다)
  e1:SetOperation(function(e,tp)
    for _=1,2 do
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_NO_DAMAGE)
      e1:SetProperty(EFFECT_FLAG_NEXT_USE)
      e1:SetTargetRange(1,0)
      e1:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e1,tp)
    end
  end)
  c:RegisterEffect(e1)
end
