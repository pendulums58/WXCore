-- WX26-P1-048 ボン・ダンス
-- 以下の２つから２つまで選ぶ。
-- ①あなたのルリグデッキからアーツ１枚をルリグトラッシュに置いてもよい。そうした場合、あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
-- ②このターンに対戦相手の効果によって他の領域に移動したあなたのライフクロス１枚につき以下を１回行う。「このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けない。」
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local ms=Duel.SelectModes(tp,0,2,aux.Stringid(id,0),aux.Stringid(id,1))
    local mask=0
    for _,m in ipairs(ms) do mask=mask|(1<<m) end
    e:SetLabel(mask)
  end)
  e1:SetOperation(function(e,tp)
    local mask=e:GetLabel()
    if (mask&1)~=0 then
      local ag=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LDECK,0,nil)
      if ag:GetCount()>0 and Duel.SelectYesNo(tp) then
        local sg=Duel.SelectCards(tp,ag,1,1)
        if sg:GetCount()>0 and Duel.SendToLrigTrash(sg,REASON_EFFECT) then
          aux.ShuffleDeck(tp)
          local top=Duel.GetDecktopGroup(tp,1):GetFirst()
          if top then Duel.SendToLife(top,REASON_EFFECT) end
        end
      end
    end
    if (mask&2)~=0 then
      local n=Duel.GetOppEffectLifeLeftCount(tp)
      for _=1,n do
        -- [の間] 次にダメージを受ける場合、代わりにダメージを受けない
        local nd=Effect.CreateEffect(e:GetHandler())
        nd:SetType(EFFECT_TYPE_FIELD)
        nd:SetCode(EFFECT_NO_DAMAGE)
        nd:SetProperty(EFFECT_FLAG_NEXT_USE)
        nd:SetTargetRange(1,0)
        nd:SetReset(RESET_PHASE+PHASE_END)
        Duel.RegisterEffect(nd,tp)
      end
    end
  end)
  c:RegisterEffect(e1)
end
